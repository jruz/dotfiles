import { describe, expect, test } from "bun:test";
import { run, type Deps } from "./codeberg.ts";

const API = "https://codeberg.org/api/v1";

type Reply = { status: number; body: unknown };

type Sent = { method: string; url: string; body: unknown; auth: string };

const pr = {
  base: { ref: "main" },
  body: "Original body",
  head: { label: "feature", ref: "feature" },
  html_url: "https://codeberg.org/test/repo/pulls/99",
  labels: [{ description: "Features", id: 1, name: "feat" }],
  merged: false,
  number: 99,
  state: "open",
  title: "Original title",
};

const labels = [
  { description: "Features", id: 1, name: "feat" },
  { description: "Refactoring", id: 2, name: "refa" },
];

const hook = {
  active: true,
  config: {
    authorization_header: "fake-hook-authorization",
    secret: "fake-hook-secret",
    url: "https://ci.example.com/hook",
  },
  created_at: "2026-01-01T12:00:00Z",
  events: ["push", "pull_request"],
  id: 10,
  type: "gitea",
  updated_at: "2026-10-01T12:00:00Z",
};

const page = "limit=50&page=1";

const reviewer = (login: string, fullName: string) => ({
  email: `${login}@noreply.codeberg.org`,
  full_name: fullName,
  login,
});

const review = (
  user: ReturnType<typeof reviewer>,
  state: string,
  official: boolean,
  dismissed: boolean,
) => ({ dismissed, official, state, user });

const alice = reviewer("alice", "Alice Doe");
const bob = reviewer("bob", "");
const carol = reviewer("carol", "Carol");
const dave = reviewer("dave", "Dave");
const erin = reviewer("erin", "Erin");

const reviews = [
  review(alice, "APPROVED", true, false),
  review(bob, "APPROVED", true, false),
  review(carol, "APPROVED", true, false),
  review(carol, "REQUEST_CHANGES", true, false),
  review(dave, "APPROVED", false, false),
  review(erin, "APPROVED", true, true),
];

const routes: Record<string, Reply> = {
  [`GET ${API}/repos/test/repo`]: {
    body: {
      archived: false,
      default_branch: "main",
      default_delete_branch_after_merge: true,
      has_releases: true,
      private: false,
    },
    status: 200,
  },
  [`PATCH ${API}/repos/test/repo`]: {
    body: { archived: true, has_releases: true, private: true },
    status: 200,
  },
  [`GET ${API}/repos/test/repo/labels?${page}`]: { body: labels, status: 200 },
  [`GET ${API}/repos/test/repo/hooks?${page}`]: { body: [hook], status: 200 },
  [`GET ${API}/repos/test/repo/pulls/99`]: { body: pr, status: 200 },
  [`GET ${API}/repos/test/repo/pulls?${page}`]: { body: [pr], status: 200 },
  [`GET ${API}/repos/test/repo/pulls?state=open&${page}`]: {
    body: [pr, { ...pr, head: { label: "other", ref: "other" }, number: 100 }],
    status: 200,
  },
  [`GET ${API}/repos/test/repo/pulls/3`]: {
    body: {
      ...pr,
      head: { label: "old-feature", ref: "refs/pull/3/head" },
      merged: true,
      number: 3,
      state: "closed",
    },
    status: 200,
  },
  [`GET ${API}/repos/test/repo/pulls/99/reviews?${page}`]: {
    body: reviews,
    status: 200,
  },
  [`POST ${API}/repos/test/repo/pulls/99/merge`]: {
    body: undefined,
    status: 200,
  },
  [`GET ${API}/forbidden`]: { body: { message: "Forbidden" }, status: 403 },
  [`POST ${API}/repos/test/repo/pulls`]: {
    body: { ...pr, body: "New body", title: "New title" },
    status: 201,
  },
  [`PATCH ${API}/repos/test/repo/pulls/99`]: {
    body: { ...pr, body: "New body", title: "Edited title" },
    status: 200,
  },
  [`PUT ${API}/repos/test/repo/issues/99/labels`]: {
    body: [labels[1]],
    status: 200,
  },
  [`DELETE ${API}/resource`]: { body: undefined, status: 204 },
  [`DELETE ${API}/repos/test/repo/hooks/10`]: { body: undefined, status: 204 },
  [`DELETE ${API}/repos/test/repo/hooks/11`]: {
    body: { message: "Forbidden" },
    status: 403,
  },
};

const parse = (raw: string): unknown => {
  try {
    const parsed: unknown = JSON.parse(raw);
    return parsed;
  } catch (error: unknown) {
    throw new Error(`invalid JSON: ${raw}`, { cause: error });
  }
};

const parseSent = (body: RequestInit["body"]): unknown =>
  typeof body === "string" ? parse(body) : undefined;

const authOf = (init: RequestInit): string => {
  const headers = new Headers(init.headers);
  const auth = headers.get("Authorization");
  if (auth === null) throw new Error("missing Authorization header");
  return auth;
};

const methodOf = (init: RequestInit): string => {
  if (init.method === undefined) throw new Error("missing method");
  return init.method;
};

const replyOf = (reply: Reply): Response => {
  const body = reply.body === undefined ? null : JSON.stringify(reply.body);
  return new Response(body, { status: reply.status });
};

const gitValues: Record<string, string> = {
  "branch --show-current": "feature",
  "remote get-url origin": "ssh://git@codeberg.org/test/repo.git",
};

const setup = (overrides: Partial<Deps>) => {
  const sent: Sent[] = [];
  const logs: string[] = [];
  const deps: Deps = {
    fetch: (url, init) => {
      const method = methodOf(init);
      sent.push({
        auth: authOf(init),
        body: parseSent(init.body),
        method,
        url,
      });
      const reply = routes[`${method} ${url}`];
      if (reply === undefined) throw new Error(`unexpected ${method} ${url}`);
      const response = replyOf(reply);
      return Promise.resolve(response);
    },
    git: (args) => {
      const command = args.join(" ");
      const value = gitValues[command];
      if (value === undefined) throw new Error(`unexpected git ${command}`);
      return Promise.resolve(value);
    },
    log: (line) => {
      logs.push(line);
    },
    readFile: (path) => Promise.resolve(`file ${path}`),
    readStdin: () => Promise.resolve("New body"),
    token: "fake-test-key",
    ...overrides,
  };
  return { deps, logs, sent };
};

const failure = async (argv: string[], deps: Deps): Promise<string> => {
  try {
    await run(argv, deps);
  } catch (error: unknown) {
    return error instanceof Error ? error.message : String(error);
  }
  throw new Error("expected a failure");
};

const json = async (argv: string[], deps: Deps): Promise<unknown> => {
  const output = await run([...argv, "--json"], deps);
  return parse(output);
};

describe("codeberg", () => {
  test("repo view reports visibility, archive and release settings", async () => {
    const { deps, sent } = setup({});
    const viewed = await json(["repo", "view", "--repo", "test/repo"], deps);
    expect(viewed).toEqual({ archived: false, private: false, releases: true });
    expect(sent[0]?.url).toBe(`${API}/repos/test/repo`);
  });

  test("repo edit patches only requested settings", async () => {
    const { deps, sent } = setup({});
    const edited = await json(
      [
        "repo",
        "edit",
        "--repo",
        "test/repo",
        "--private",
        "true",
        "--archived",
        "true",
      ],
      deps,
    );
    expect(edited).toEqual({ archived: true, private: true, releases: true });
    expect(sent[0]?.method).toBe("PATCH");
    expect(sent[0]?.body).toEqual({ archived: true, private: true });
  });

  test("repo edit requires a setting", async () => {
    const { deps, sent } = setup({});
    const message = await failure(
      ["repo", "edit", "--repo", "test/repo"],
      deps,
    );
    expect(message).toBe("specify --private and/or --archived");
    expect(sent).toEqual([]);
  });

  test("pr list returns summaries", async () => {
    const { deps } = setup({});
    const listed = await json(["pr", "list", "--repo", "test/repo"], deps);
    expect(listed).toEqual([
      {
        base: "main",
        head: "feature",
        labels: ["feat"],
        number: 99,
        state: "open",
        title: "Original title",
        url: "https://codeberg.org/test/repo/pulls/99",
      },
    ]);
  });

  test("pr list encodes state", async () => {
    const { deps, sent } = setup({});
    await run(["pr", "list", "--state", "open"], deps);
    expect(sent[0]?.url).toBe(
      `${API}/repos/test/repo/pulls?state=open&${page}`,
    );
  });

  test("pr view prints text with body", async () => {
    const { deps, logs } = setup({});
    const viewed = await run(["pr", "view", "99"], deps);
    const expected = [
      "base: main",
      "head: feature",
      "labels: feat",
      "number: 99",
      "state: open",
      "title: Original title",
      "url: https://codeberg.org/test/repo/pulls/99",
      "body: Original body",
    ].join("\n");
    expect(viewed).toBe(expected);
    expect(logs).toEqual([]);
  });

  test("pr view shows merged PRs by branch name", async () => {
    const { deps } = setup({});
    const viewed = await json(["pr", "view", "3"], deps);
    expect(viewed).toMatchObject({ head: "old-feature", state: "merged" });
  });

  test("pr view resolves the current branch PR", async () => {
    const { deps, sent } = setup({});
    const viewed = await json(["pr", "view"], deps);
    expect(viewed).toMatchObject({ number: 99 });
    const urls = sent.map((request) => request.url);
    expect(urls).toEqual([
      `${API}/repos/test/repo/pulls?state=open&${page}`,
      `${API}/repos/test/repo/pulls/99`,
    ]);
  });

  test("pr view fails without a matching open PR", async () => {
    const { deps } = setup({ git: () => Promise.resolve("missing") });
    const message = await failure(["pr", "view", "--repo", "test/repo"], deps);
    expect(message).toBe(
      "resolve current pr: expected one open PR for branch 'missing', found 0; pass its number",
    );
  });

  test("labels lists every label", async () => {
    const { deps } = setup({});
    const listed = await run(["labels"], deps);
    const expected = [
      "description: Features\nid: 1\nname: feat",
      "description: Refactoring\nid: 2\nname: refa",
    ].join("\n\n");
    expect(listed).toBe(expected);
  });

  test("labels follows pagination", async () => {
    const full = Array.from({ length: 50 }, (_, id) => ({
      description: "",
      id,
      name: `label-${id}`,
    }));
    const { deps } = setup({
      fetch: (url) => {
        const body = url.endsWith("page=1") ? full : [labels[0]];
        const response = Response.json(body);
        return Promise.resolve(response);
      },
    });
    const listed = await json(["labels"], deps);
    expect(listed).toHaveLength(51);
  });

  test("webhooks detects the repository and prints safe fields", async () => {
    const { deps, sent } = setup({});
    const output = await run(["webhooks"], deps);
    const expected = [
      "active: true",
      "created_at: 2026-01-01T12:00:00Z",
      "events: push, pull_request",
      "id: 10",
      "type: gitea",
      "updated_at: 2026-10-01T12:00:00Z",
      "url: https://ci.example.com/hook",
    ].join("\n");
    expect(output).toBe(expected);
    expect(sent[0]?.url).toBe(`${API}/repos/test/repo/hooks?${page}`);
  });

  test("webhooks JSON and verbose logs exclude secret fields", async () => {
    const { deps, logs } = setup({});
    const output = await run(["webhooks", "--json", "--verbose"], deps);
    const parsed = parse(output);
    expect(parsed).toEqual([
      {
        active: true,
        created_at: "2026-01-01T12:00:00Z",
        events: ["push", "pull_request"],
        id: 10,
        type: "gitea",
        updated_at: "2026-10-01T12:00:00Z",
        url: "https://ci.example.com/hook",
      },
    ]);
    const rendered = [output, ...logs].join("\n");
    expect(rendered).not.toContain("fake-hook-secret");
    expect(rendered).not.toContain("fake-hook-authorization");
    expect(rendered).not.toContain("fake-test-key");
  });

  test("webhooks honors an explicit repository without git", async () => {
    const { deps } = setup({
      git: () => Promise.reject(new Error("unexpected git")),
    });
    const listed = await json(["webhooks", "--repo", "test/repo"], deps);
    expect(listed).toHaveLength(1);
  });

  test("webhooks follows pagination and includes inactive hooks", async () => {
    const full = Array.from({ length: 50 }, (_, id) => ({ ...hook, id }));
    const urls: string[] = [];
    const { deps } = setup({
      fetch: (url) => {
        urls.push(url);
        const body = url.endsWith("page=1")
          ? full
          : [{ ...hook, active: false, id: 50 }];
        const response = Response.json(body);
        return Promise.resolve(response);
      },
    });
    const listed = await json(["webhooks"], deps);
    expect(listed).toHaveLength(51);
    expect(listed).toContainEqual({
      active: false,
      created_at: "2026-01-01T12:00:00Z",
      events: ["push", "pull_request"],
      id: 50,
      type: "gitea",
      updated_at: "2026-10-01T12:00:00Z",
      url: "https://ci.example.com/hook",
    });
    expect(urls).toEqual([
      `${API}/repos/test/repo/hooks?limit=50&page=1`,
      `${API}/repos/test/repo/hooks?limit=50&page=2`,
    ]);
  });

  test("webhooks strips URL credentials and query parameters", async () => {
    const body = [
      {
        ...hook,
        config: {
          url: "https://fake-user:fake-password@ci.example.com/hook?token=fake-query#fake-fragment",
        },
      },
    ];
    const response = Response.json(body);
    const { deps } = setup({ fetch: () => Promise.resolve(response) });
    const listed = await json(["webhooks"], deps);
    const expected = [{ url: "https://ci.example.com/hook" }];
    expect(listed).toMatchObject(expected);
  });

  test("webhooks returns an empty JSON list when none exist", async () => {
    const response = Response.json([]);
    const { deps } = setup({ fetch: () => Promise.resolve(response) });
    const listed = await json(["webhooks"], deps);
    expect(listed).toEqual([]);
  });

  test("webhooks rejects malformed events", async () => {
    const body = [{ ...hook, events: [42] }];
    const response = Response.json(body);
    const { deps } = setup({ fetch: () => Promise.resolve(response) });
    const message = await failure(["webhooks"], deps);
    expect(message).toBe("expected webhook event to be a string");
  });

  test("webhooks delete removes only the requested hook", async () => {
    const { deps, sent } = setup({});
    const deleted = await json(["webhooks", "delete", "10"], deps);
    expect(deleted).toEqual({ id: 10, repo: "test/repo", state: "deleted" });
    expect(sent).toHaveLength(1);
    expect(sent[0]).toMatchObject({
      body: undefined,
      method: "DELETE",
      url: `${API}/repos/test/repo/hooks/10`,
    });
  });

  test("webhooks delete supports an explicit repository", async () => {
    const { deps } = setup({
      git: () => Promise.reject(new Error("unexpected git")),
    });
    const output = await run(
      ["webhooks", "delete", "10", "--repo", "test/repo"],
      deps,
    );
    expect(output).toBe("id: 10\nrepo: test/repo\nstate: deleted");
  });

  test("webhooks delete requires an ID before requesting anything", async () => {
    const { deps, sent } = setup({});
    const message = await failure(["webhooks", "delete"], deps);
    expect(message).toBe("missing <id>");
    expect(sent).toEqual([]);
  });

  test.each(["0", "1.5", "invalid", "9007199254740992"])(
    "webhooks delete rejects ID %s",
    async (id) => {
      const { deps, sent } = setup({});
      const message = await failure(["webhooks", "delete", id], deps);
      expect(message).toBe(`expected a webhook ID, got '${id}'`);
      expect(sent).toEqual([]);
    },
  );

  test("webhooks delete reports API failures", async () => {
    const { deps } = setup({});
    const message = await failure(["webhooks", "delete", "11"], deps);
    expect(message).toBe(
      'request: Codeberg returned HTTP 403 for DELETE repos/test/repo/hooks/11: {"message":"Forbidden"}',
    );
  });

  test("webhooks delete help does not send a request", async () => {
    const { deps, sent } = setup({});
    const output = await run(["webhooks", "delete", "--help"], deps);
    expect(output).toStartWith("codeberg webhooks delete <id>");
    expect(output).toContain("--repo");
    expect(sent).toEqual([]);
  });

  test("pr create resolves head, base and label", async () => {
    const { deps, sent } = setup({});
    const created = await json(
      ["pr", "create", "New title", "--body-file", "-", "--label", "feat"],
      deps,
    );
    expect(created).toMatchObject({ labels: ["feat"], title: "New title" });
    expect(sent.at(-1)?.body).toEqual({
      base: "main",
      body: "New body",
      head: "feature",
      labels: [1],
      title: "New title",
    });
  });

  test("pr create requires a label", async () => {
    const { deps } = setup({});
    const message = await failure(
      ["pr", "create", "New title", "--body-file", "body.md"],
      deps,
    );
    expect(message).toBe("--label is required");
  });

  test("pr create fails on a missing label", async () => {
    const { deps } = setup({});
    const message = await failure(
      ["pr", "create", "Title", "--body-file", "-", "--label", "missing"],
      deps,
    );
    expect(message).toBe(
      "resolve label: label 'missing' does not exist in test/repo",
    );
  });

  test("pr edit patches fields and replaces labels", async () => {
    const { deps, sent } = setup({});
    const argv = ["pr", "edit", "99", "--title", "Edited title"];
    const edited = await json(
      [...argv, "--body-file", "-", "--label", "refa"],
      deps,
    );
    expect(edited).toMatchObject({ labels: ["refa"], title: "Edited title" });
    const patch = sent.find((request) => request.method === "PATCH");
    expect(patch?.body).toEqual({ body: "New body", title: "Edited title" });
    expect(sent.at(-1)?.body).toEqual({ labels: [2] });
  });

  test("pr edit with only a label reads the PR", async () => {
    const { deps, sent } = setup({});
    const edited = await json(["pr", "edit", "99", "--label", "refa"], deps);
    expect(edited).toMatchObject({ labels: ["refa"], title: "Original title" });
    const patched = sent.some((request) => request.method === "PATCH");
    expect(patched).toBe(false);
  });

  test("pr edit reads the body from a file", async () => {
    const { deps, sent } = setup({});
    await run(["pr", "edit", "99", "--body-file", "body.md"], deps);
    expect(sent[0]?.body).toEqual({ body: "file body.md" });
  });

  test("pr edit requires a change", async () => {
    const { deps } = setup({});
    const message = await failure(["pr", "edit", "99"], deps);
    expect(message).toBe(
      "pass at least one of --title, --body-file or --label",
    );
  });

  test("pr merge squashes with the same message as the web UI", async () => {
    const { deps, sent } = setup({});
    const merged = await json(["pr", "merge", "99"], deps);
    expect(merged).toMatchObject({ number: 99 });
    const merge = sent.find((request) => request.method === "POST");
    expect(merge?.url).toBe(`${API}/repos/test/repo/pulls/99/merge`);
    expect(merge?.body).toEqual({
      Do: "squash",
      MergeMessageField: [
        "Reviewed-on: https://codeberg.org/test/repo/pulls/99",
        "Reviewed-by: Alice Doe <alice@noreply.codeberg.org>",
        "Reviewed-by: bob <bob@noreply.codeberg.org>",
      ].join("\n"),
      MergeTitleField: "Original title (#99)",
      delete_branch_after_merge: true,
    });
  });

  test("pr merge resolves the current branch PR", async () => {
    const { deps, sent } = setup({});
    await run(["pr", "merge"], deps);
    const merge = sent.find((request) => request.method === "POST");
    expect(merge?.url).toBe(`${API}/repos/test/repo/pulls/99/merge`);
  });

  test("api posts a JSON body by default", async () => {
    const body = JSON.stringify({ title: "New title" });
    const { deps, sent } = setup({ readFile: () => Promise.resolve(body) });
    const posted = await run(
      ["api", "repos/test/repo/pulls", "--body-file", "body.json"],
      deps,
    );
    const parsed = parse(posted);
    expect(parsed).toMatchObject({ title: "New title" });
    expect(sent[0]).toMatchObject({
      auth: "token fake-test-key",
      method: "POST",
    });
  });

  test("api prints nothing for an empty response", async () => {
    const { deps } = setup({});
    const output = await run(["api", "resource", "--method", "delete"], deps);
    expect(output).toBe("");
  });

  test("api rejects unsupported methods", async () => {
    const { deps } = setup({});
    const message = await failure(
      ["api", "resource", "--method", "OPTIONS"],
      deps,
    );
    expect(message).toBe("supported methods: GET, POST, PATCH, PUT, DELETE");
  });

  test("api rejects GET with a body", async () => {
    const { deps } = setup({ readStdin: () => Promise.resolve("{}") });
    const message = await failure(
      ["api", "resource", "--method", "GET", "--body-file", "-"],
      deps,
    );
    expect(message).toBe("request: GET requests cannot have a body");
  });

  test("api names the step for an invalid JSON body", async () => {
    const { deps } = setup({});
    const message = await failure(
      ["api", "resource", "--body-file", "-"],
      deps,
    );
    expect(message).toStartWith("parse JSON body: ");
  });

  test("HTTP errors name the method and endpoint", async () => {
    const { deps } = setup({});
    const message = await failure(["api", "forbidden"], deps);
    expect(message).toBe(
      'request: Codeberg returned HTTP 403 for GET forbidden: {"message":"Forbidden"}',
    );
  });

  test("a missing token fails before any request", async () => {
    const { deps, sent } = setup({ token: undefined });
    const message = await failure(["labels"], deps);
    expect(message).toBe("request: CODEBERG_TOKEN is required");
    expect(sent).toEqual([]);
  });

  test("invalid repositories are rejected", async () => {
    const { deps } = setup({});
    const message = await failure(["labels", "--repo", "invalid"], deps);
    expect(message).toBe(
      "resolve repository: expected owner/repo, got 'invalid'",
    );
  });

  test.each([
    "git@codeberg.org:test/repo.git",
    "https://codeberg.org/test/repo",
    "ssh://git@codeberg.org/test/repo",
    "ssh://codeberg.org/test/repo.git",
    "git@github.com:test/repo.git",
    "https://gitlab.example.com/test/repo.git",
    "ssh://user@git.example.com:2222/test/repo.git",
  ])("origin %s resolves the repository", async (origin) => {
    const { deps, sent } = setup({ git: () => Promise.resolve(origin) });
    await run(["labels"], deps);
    expect(sent[0]?.url).toBe(`${API}/repos/test/repo/labels?${page}`);
  });

  test("invalid origins fail clearly", async () => {
    const { deps } = setup({ git: () => Promise.resolve("invalid") });
    const message = await failure(["labels"], deps);
    expect(message).toBe(
      "resolve repository: cannot extract owner/repo from origin 'invalid'",
    );
  });

  test("verbose logs steps without the token", async () => {
    const { deps, logs } = setup({});
    await run(["labels", "--verbose"], deps);
    expect(logs.length).toBeGreaterThan(0);
    const logged = logs.join("\n");
    expect(logged).not.toContain("fake-test-key");
  });

  test("help lists every flag of a command", async () => {
    const { deps } = setup({});
    const help = await run(["pr", "create", "--help"], deps);
    expect(help).toContain("detected from any Git origin");
    const flags = ["body-file", "label", "repo", "base", "head", "json"];
    [...flags, "verbose"].forEach((flag) => {
      expect(help).toContain(`--${flag}`);
    });
  });

  test("unknown commands fail with usage", async () => {
    const { deps } = setup({});
    const message = await failure(["pr", "close"], deps);
    expect(message).toStartWith("unknown command 'pr close'");
  });
});

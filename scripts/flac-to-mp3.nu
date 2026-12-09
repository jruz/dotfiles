#!/usr/bin/env nu

use std/log

def convert []: record<source: string, destination: string> -> string {
    let track = $in
    log info $"Converting ($track.source)"
    (^ffmpeg -hide_banner -loglevel error -nostdin -n
        -i $track.source -map 0:a:0 -map '0:v?' -map_metadata 0
        -c:a libmp3lame -b:a 320k -c:v copy -id3v2_version 3
        $track.destination)
    $track.destination
}

# Convert FLAC files in a directory to MP3.
def main [
    path?: directory # Directory containing FLAC files, defaults to the current directory.
]: nothing -> nothing {
    let threads = (sys cpu | length)
    let folder = if $path == null { pwd } else { $path | path expand --strict }
    let files = (ls $folder
        | where type == file
        | where ($it.name | path parse | get extension | str lowercase) == "flac"
        | get name
        | sort)
    if ($files | is-empty) {
        log error $",flac-to-mp3: no FLAC files in ($folder)"
        exit 1
    }
    let output = ($folder | path join "mp3")
    let tracks = ($files | each {|file| {
        source: $file
        destination: ($output | path join $"($file | path parse | get stem).mp3")
    } })
    for track in $tracks {
        if ($track.destination | path exists) {
            log error $",flac-to-mp3: output already exists: ($track.destination)"
            exit 1
        }
    }
    mkdir $output
    let converted = ($tracks
        | par-each --threads $threads { convert }
        | collect
        | length)
    print $"Converted ($converted) files to ($output)"
}

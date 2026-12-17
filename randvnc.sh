#!/bin/bash

proc() {

    clear
    echo 'Finding...'

    json="$(curl -s "https://computernewb.com/vncresolver/api/v1/$1")"
    if [ -z "$json" ]; then
        echo "Error fetching from API"
        exit 1
    fi

    client="$(jq -r '.desktop_name' <<< "$json")"
    ip="$(jq -r '.ip_address' <<< "$json")"
    port="$(jq -r '.port' <<< "$json")"

    echo -n "Trying $ip:$port"
    [ ! -z "$client" ] && echo -n " ($client)"
    echo -n "..."
    if { [ ! -z "$MATCH" ] && ! grep -P -- "$MATCH" <<< "$client"; } || ! nc -w 1 -z -- "$ip" "$port" &> /dev/null; then
        echo " failed"
        sleep 0.25
        return
    fi
    echo
    echo

    id="$(jq -r '.id' <<< "$json")"
    pass="$(jq -r '.password' <<< "$json")"
    loc="$(jq -r '.geo_city' <<< "$json") $(jq -r '.geo_state' <<< "$json") $(jq -r '.geo_country' <<< "$json")"
    res="$(jq -r '.width' <<< "$json")x$(jq -r '.height' <<< "$json")"
    svc="$(jq -r '.asn' <<< "$json")"

    echo "IP:         $ip:$port"
    echo "Password:   $pass"
    echo "Client:     $client"
    echo "Location:   $loc"
    echo "Resolution: $res"
    echo "Service:    $svc"
    echo "ID:         $id"

    echo
    curl -sL "https://computernewb.com/vncresolver/api/v1/screenshot/$id" | img2sixel -h 240

    echo -n "$id" | wl-copy

    printf '\n\aConnect [y/N]? '

    read -r -n 256 -t 0.1
    read -rs -n 1 c

    [ "$c" != "y" ] && return

    remote-viewer -s "vnc://$ip:$port"
    sleep 0.25

}

if [ -z "$SEARCH" ]; then
    while :; do
        proc 'random' < /dev/tty
    done
else
    while IFS= read -r line; do
        if [ ! -z "$AFTER" ]; then
            if [ "$line" == "$AFTER" ]; then
                unset AFTER
            fi
            continue
        fi
        proc "id/$line" < /dev/tty
    done < <(curl -s "https://computernewb.com/vncresolver/api/v1/search?$SEARCH" | jq -r '.results[]')
fi

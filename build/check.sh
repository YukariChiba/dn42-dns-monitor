#!/bin/bash

mkdir -p data

REGDIR=./registry

DELESERVERS=(
    b.delegation-servers.dn42
    j.delegation-servers.dn42
    i.delegation-servers.dn42
    d.delegation-servers.dn42
    k.delegation-servers.dn42
    l.delegation-servers.dn42
)
DELESERVERS=$(printf ",%s" "${DELESERVERS[@]}")
DELESERVERS=${DELESERVERS:1}

RECURSERVERS=(
    a0.recursive-servers.dn42
    a3.recursive-servers.dn42
)
RECURSERVERS=$(printf ",%s" "${RECURSERVERS[@]}")
RECURSERVERS=${RECURSERVERS:1}

if [ ! -d $REGDIR/.git ]; then
    mkdir -p $REGDIR
    git clone https://git.lantian.pub/backup/dn42-registry $REGDIR
else
    pushd $REGDIR
    git pull
    popd
fi

DNSDIR=$REGDIR/data/dns/

selftest=$(zdns --name-servers=$RECURSERVERS AAAA dns-monitor.gensokyo.dn42 -q | jq -r '.results.AAAA.data.answers[]? | select(.type=="AAAA").answer')
[ "$selftest" != "" ] || exit 0

echo "gen nameservers.json"
#[ -f "data/nameservers.json" ] || \
ls $DNSDIR | zdns --name-servers=$DELESERVERS NS --output-file=data/nameservers.json

echo "gen mx.json"
#[ -f "data/mx.json" ] || \
ls $DNSDIR | zdns --name-servers=$RECURSERVERS MX --output-file=data/mx.json

echo "gen nameservers.txt"
#[ -f "data/nameservers.txt" ] || \
jq -r '.name as $domain | [.results.NS.data.additionals[]? | select(.type == "A" or .type == "AAAA").answer] | unique[] | $domain + "," + .' data/nameservers.json | tee data/nameservers.txt

echo "gen probe.json"
#[ -f "data/probe.json" ] || \
zdns SOA --dnssec --input-file=data/nameservers.txt --output-file=data/probe.json

echo "gen probe.resuolt.json"
#[ -f "data/probe.result.json" ] || \
jq -r '[inputs] | reduce .[] as $d (null; .[$d.name] += [$d.results.SOA])' data/probe.json > data/probe.result.json

echo "gen mx.result.sjon"
#[ -f "data/mx.result.json" ] || \
jq -r '.name as $domain | .results.MX.data.answers[]? | select(.type == "MX") | {$domain:.}' data/mx.json | jq -sr add > data/mx.result.json

echo "compressing"
cat data/mx.result.json | gzip > data/mx.result.json.gz.txt
cat data/probe.result.json | gzip > data/probe.result.json.gz.txt

echo "gen timestamp.json"
date +%s | jq -r '{timestamp:.}' > data/timestamp.json

echo "succeeded"

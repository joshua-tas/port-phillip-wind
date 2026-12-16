#!/usr/bin/env bash
# Port-authority REMS API (RPS "metocean" sites, e.g. TasPorts) -> data/rems.json: wind stations, current meters and a
# tide gauge, each with the last 24 h at 10-minute resolution. The website reads the same API live; this file feeds the logs.
# Configured in config/site.json -> rems. Needs: curl, jq.
set -u
cd "$(dirname "$0")/.."
mkdir -p data
CFG=config/site.json
API=$(jq -r '.rems.api // empty' $CFG)
[ -n "$API" ] || { echo "no REMS configured"; exit 0; }
NOW=$(date -u +%Y-%m-%dT%H:%M:%SZ)
rems(){ # view duration_ms minInterval
  local P; P=$(jq -nc --argjson v "$1" --arg ts "$(date -u +%Y-%m-%dT%H:%M:%S.000Z)" --argjson d "$2" --arg mi "$3" \
    '{viewid:$v,timestamp:$ts,duration:$d,retrieveLatest:false,timeOffset:0,minInterval:$mi,decimateData:false,padMissingValues:false}')
  curl -sf -m 60 -G --data-urlencode "Parameters=$P" "$API"; }
EMPTY='{"Models":[]}'
WV=$(jq -r '.rems.wind.view // empty' $CFG); W=$EMPTY; [ -n "$WV" ] && { W=$(rems "$WV" 86400000 00:10:00) || W=$EMPTY; }
TV=$(jq -r '.rems.tide.view // empty' $CFG); T=$EMPTY; [ -n "$TV" ] && { T=$(rems "$TV" 86400000 00:10:00) || T=$EMPTY; }
# one file per current-meter view
echo '{}' > /tmp/rems_cur.json
for v in $(jq -r '[.rems.cur[]?.view]|unique[]' $CFG); do
  c=$(rems "$v" 86400000 00:10:00) || c=$EMPTY
  jq --arg v "$v" --argjson c "$c" '. + {($v):$c}' /tmp/rems_cur.json > /tmp/rems_cur2.json && mv /tmp/rems_cur2.json /tmp/rems_cur.json
done
jq -n -c --arg now "$NOW" --slurpfile cfg $CFG --argjson W "$W" --argjson T "$T" --slurpfile C /tmp/rems_cur.json '
def num: (try tonumber catch null) | if . != . then null else . end;
def iso: (./1000|floor|todate);
def ser(m; f): [(m // []) | reverse[] | .Timestamp as $t | .FieldsJson as $x | [($t|iso)] + (f|map($x[.]|num))];
($cfg[0].rems) as $r
| ($r.wind.keys // ["WS60s10m","WS3s10m","WD60s"]) as $wk
| ($r.cur_keys // ["Speed0","Direction0","Speed1","Direction1","Speed2","Direction2","Speed3","Direction3"]) as $ck
| ($r.tide.keys // ["Tide1","PredTide1","ResidTideHt"]) as $tk
| {updated:$now,
   wind:[($r.wind.stations // [])[] | . as $s | ser($W.Models; [$wk[]|"\($s.eq).\(.)"]) as $h
         | {id:("rw"+$s.eq),name:$s.name,lat:$s.lat,lon:$s.lon,h:$h}
         | . + (if ($h|length)>0 then {time:$h[-1][0],kn:$h[-1][1],gust:$h[-1][2],dir:$h[-1][3]} else {} end)] | map(select(.kn != null)),
   cur:[($r.cur // [])[] | . as $s | ser(($C[0][$s.view].Models); [$ck[]|"\($s.eq).\(.)"]) as $h
         | {id:("rc"+$s.eq),name:$s.name,lat:$s.lat,lon:$s.lon,h:$h}
         | . + (if ($h|length)>0 then {time:$h[-1][0],kn:$h[-1][1],dir:$h[-1][2],bands:$h[-1][3:]} else {} end)] | map(select(.kn != null)),
   tide:(if $r.tide then (ser($T.Models; [$tk[]|"\($r.tide.eq).\(.)"]) as $h
         | {id:("rt"+$r.tide.eq),name:$r.tide.name,lat:$r.tide.lat,lon:$r.tide.lon,h:$h}
         | . + (if ($h|length)>0 then {time:$h[-1][0],m:$h[-1][1],p:$h[-1][2],r:$h[-1][3]} else {} end)) else null end)}' > /tmp/rems_new.json \
 && [ "$(jq '(.wind|length)+(.cur|length)+(if .tide then 1 else 0 end)' /tmp/rems_new.json)" -gt 0 ] && mv /tmp/rems_new.json data/rems.json
echo "rems.json: $(jq -c '[(.wind|length),(.cur|length),(.tide.h|length)]' data/rems.json 2>/dev/null)"

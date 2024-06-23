#!/bin/bash

# images db is created with:
# docker images --format '{{ .ID }}|{{ .Repository }}:{{ .Tag }}' | awk_flatten0r -F'|' -p 1 -o 2

dryrun=

ifold="."
ihash=".\+"

OPTIND=
while getopts 'd:h:n' flag
do
  case "${flag}" in
    d)  ifold="${OPTARG%%/}";;
    h)  ihash="${OPTARG}";;
    n)  dryrun=echo; echo -ne "\n*** DRY-RUN ***\n\n";;
  esac
  shift $(( ${OPTIND} - 1 ))
  OPTIND=
done

echo "Looking in: ${ifold}" >&2
echo "For hashes: ${ihash}" >&2

for rt in $( grep "^${ihash}|" "${ifold}/images-tags.lst" )
do
  i=$( echo ${rt} | cut -d'|' -f 1 )
  OIFS="${IFS}"
  IFS=','
    ts=$( echo ${rt} | cut -d'|' -f 2 )
  IFS="${OIFS}"

  if [[ "x${ts}" == "x" ]]
  then
    read -p "Couldn't find tags; pausing..." >&2
  else 
    read -p "Restore: ${rt}"
    ${dryrun} docker load -i "${ifold}/${i}"
  fi

  for t in ${ts[@]} 
  do 
    if [[ "${t}" != "<none>:<none>" ]]
    then 
      docker tag "${i}" "${t}" 
      ${dryrun} docker tag "${i}" "${t}" 
    fi
  done

done

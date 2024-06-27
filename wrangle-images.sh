#!/bin/bash

# images db is created with:
# docker images --format '{{ .ID }}|{{ .Repository }}:{{ .Tag }}' | awk_flatten0r -F'|' -p 1 -o 2

dryrun=
force=1

doBackup=1

ifold="."
ihash=".\+"
rfile="images-tags.lst"

list=1

OPTIND=
while getopts 'B3d:fh:ln' flag
do
  case "${flag}" in
    B)  doBackup=0;;
    d)  ifold="${OPTARG%%/}";;
    f)  force=0;;
    h)  ihash="${OPTARG}";;
    n)  dryrun=echo; echo -ne "\n*** DRY-RUN ***\n\n";;
    l)  list=0;;
    \?)  echo -ne "\n  $( basename ${0} ) -d <dir> [ -h <hash> ]\n\n"; exit 1;;
  esac
  shift $(( ${OPTIND} - 1 ))
  OPTIND=
done

echo -ne "Looking in: ${ifold}/${rfile}\n"   >&2
echo -ne "For hashes: ${ihash}\n\n" >&2

for rt in $( grep "^${ihash}|" "${ifold}/images-tags.lst" )
do
  restore=1
  i=$( echo ${rt} | cut -d'|' -f 1 )
  OIFS="${IFS}"
  IFS=','
    ts=$( echo ${rt} | cut -d'|' -f 2 )
  IFS="${OIFS}"

  if [[ "x${ts}" == "x" ]]
  then
    read -p "Couldn't find tags; pausing..." >&2
  else 
    gum confirm "Restore: ${rt}?"
    restore=$?
    if [[ ${restore} -eq 0 ]]
    then  
      echo -n "ACTN¦ "
      ${dryrun} docker load -i "${ifold}/${i}"

      for t in ${ts[@]} 
      do 
        if [[ "${t}" != "<none>:<none>" ]]
        then 
          echo -n "ACTN¦ "
          ${dryrun} docker tag "${i}" "${t}" 
        fi
      done

    elif [[ ${restore} -eq 130 ]]
    then
      break
    fi

  fi
done

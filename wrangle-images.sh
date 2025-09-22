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
while getopts 'Bd:fhi:ln' flag
do
  case "${flag}" in
    B)  doBackup=0;;
    d)  ifold="${OPTARG%%/}";;
    f)  force=0;;
    h)  echo -ne "\n  usg: wrangle-images.sh [-B] [-fghln] [-d <idir>] [-i <hash>]\n\n"; exit 0;;
    i)  ihash="${OPTARG}";;
    l)  list=0;;
    n)  dryrun=echo; echo -ne "\n*** DRY-RUN ***\n\n";;
    \?)  echo -ne "\n  $( basename ${0} ) -d <dir> [ -h <hash> ]\n\n"; exit 1;;
  esac
  shift $(( ${OPTIND} - 1 ))
  OPTIND=
done

rpath="${ifold}/${rfile}"

function parseRepoFile(){
  local list=${1}
  if [[ ${list} -eq 0 ]]
  then
    cat "${ifold}/${rfile}" | sort -t'|' -k 2 | gum choose --no-limit
  else
    grep "^${ihash}|" "${ifold}/${rfile}" | sort -t'|' -k 2
  fi
}

function generateRepoFile() {
  # echo -ne "INFO¦ "
  echo -ne "INFO¦ Attempting to generate backup repo file: ${rpath}\n"
  if [[ -r "${rpath}" ]]
  then
    echo -ne "INFO¦ Cowardly refusing to overwrite the existing file\n"
    exit 3
  fi

  docker images --format '{{ .ID }}|{{ .Repository }}:{{ .Tag }}' | awk_flatten0r -F'|' -p 1 -o 2 | tee "${rpath}" 1>&2
  echo -ne "ACTN¦ Repo file created\n"

  for i in $( docker images -q )
  do
    rt="$( grep ${i} ${rpath} | cut -d'|' -f 2 )"
    local imsg="${rt} to ${ifold}/${i}"

    gum confirm "Backup: (${i}) ${rt} (ctrl-c to quit)?"
    doBackup=${?}
    if [[ ${doBackup} -eq 0 ]]
    then
      gum spin --title "Saving docker image: ${imsg}" -- docker save -o "${i}" "${i}" && echo "INFO¦ Docker image saved: ${imsg}"
    elif [[ ${doBackup} -eq 130 ]]
    then
      break
    else
      echo -ne "INFO¦ skipping backup of image: ${imsg}\n"
    fi
  done
  echo -ne "INFO¦ Images saved to: ${ifold}"
}

function restoreImages() {

  echo -ne "Looking in: ${rpath}\n"   >&2
  echo -ne "For hashes: ${ihash}\n" >&2

  if [[ ! -r "${rpath}" ]]
  then
    echo -ne "\nCannot find repofile! ${rpath}\n\n" >&2
    exit 2
  fi



  for rt in $( parseRepoFile ${list} )
  do
    restore=${force:-1}
    i=$( echo ${rt} | cut -d'|' -f 1 )
    OIFS="${IFS}"
    IFS=','
      ts=$( echo ${rt} | cut -d'|' -f 2 )
    IFS="${OIFS}"

    if [[ -z "${ts}" ]]
    then
      read -p "Couldn't find tags; pausing..." >&2
    else
      gum confirm "Restore: ${rt} (ctrl-c to quit)?"
      restore=$?
      if [[ ${restore} -eq 0 ]]
      then
        echo -n "ACTN¦ "
        ${dryrun} docker load -i "${ifold}/${i}"

        for t in "${ts[@]}"
        do
          if [[ "${t}" != "<none>:<none>" ]]
          then
            ${dryrun} docker tag "${i}" "${t}"
            echo -ne "ACTN¦ Tagged image ${i} as ${t}\n"
          fi
        done

      elif [[ ${restore} -eq 130 ]]
      then
        break
      else
        echo -ne "INFO¦ refusing to restore image-tag: ${rt}\n"
      fi

    fi
  done
}

if [[ ${doBackup} -eq 0 ]]
then
  generateRepoFile
else
  restoreImages
fi

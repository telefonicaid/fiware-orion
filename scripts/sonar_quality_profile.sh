#!/bin/bash
# Copyright 2026 Telefonica Investigacion y Desarrollo, S.A.U
#
# This file is part of Orion Context Broker.
#
# Orion Context Broker is free software: you can redistribute it and/or
# modify it under the terms of the GNU Affero General Public License as
# published by the Free Software Foundation, either version 3 of the
# License, or (at your option) any later version.
#
# Orion Context Broker is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the GNU Affero
# General Public License for more details.
#
# You should have received a copy of the GNU Affero General Public License
# along with Orion Context Broker. If not, see http://www.gnu.org/licenses/.
#
# For those usages not covered by this license please contact with
# iot_support at tid dot es

# Applies the quality profile versioned in this repository to the SonarQube project: creates (or overwrites)
# the profile and associates it to the project.
#
# Environment:
#   SONAR_PROFILE_TOKEN  Token of a user with the global 'Administer Quality Profiles' permission
#
# The SonarQube URL is taken from sonar-project.properties and not from the environment, so the token can't be sent
# to a different server without changing a file of this repository

set -euo pipefail

cd "$(dirname "$0")/.."

PROFILE_FILE=sonar/cxx-quality-profile.xml
: "${SONAR_PROFILE_TOKEN:?is required}"

HOST_URL=$(sed -n 's/^sonar.host.url=//p' sonar-project.properties)
PROJECT_KEY=$(sed -n 's/^sonar.projectKey=//p' sonar-project.properties)
# Parsed as XML, so the script doesn't depend on how the file is formatted
PROFILE_NAME=$(python3 -c 'import sys, xml.etree.ElementTree as ET; print(ET.parse(sys.argv[1]).findtext("name"))' $PROFILE_FILE)
EXPECTED=$(python3 -c 'import sys, xml.etree.ElementTree as ET; print(len(ET.parse(sys.argv[1]).findall("rules/rule")))' $PROFILE_FILE)

# The token is passed through stdin, as the command line is visible to other processes. Only HTTPS is allowed and
# redirections are not followed
function sonar_post()
{
  local path=$1
  shift
  curl -sS --fail-with-body --proto '=https' -H @- "$@" "${HOST_URL%/}/api/qualityprofiles/$path" <<< "Authorization: Bearer $SONAR_PROFILE_TOKEN"
}

result=$(sonar_post restore -F "backup=@$PROFILE_FILE") || { echo "Error restoring the quality profile: $result"; exit 1; }
applied=$(sed -n 's/.*"ruleSuccesses":\([0-9]*\).*/\1/p' <<< "$result")

# SonarQube silently skips the rules it doesn't know (e.g. a typo in the key)
if [ "$applied" != "$EXPECTED" ]
then
  echo "Error: $PROFILE_FILE has $EXPECTED rules, but SonarQube has applied ${applied:-none}: $result"
  exit 1
fi

sonar_post add_project --data-urlencode "language=cxx" --data-urlencode "qualityProfile=$PROFILE_NAME" --data-urlencode "project=$PROJECT_KEY"

echo "Quality profile '$PROFILE_NAME' applied ($applied rules)"

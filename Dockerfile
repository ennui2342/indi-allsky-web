# Thin layer over upstream indi-allsky's own docker/Dockerfile.gunicorn,
# built from the commit in UPSTREAM_REF (see .github/workflows/build.yml).
# Two additions and one removal:
# - expire.sh, so the expiry CronJob can run from the same image as the web pod;
# - wsgi-logging.py, appended to upstream's wsgi.py so the app logs to stderr
#   rather than a syslog socket that doesn't exist in a pod. The build fails if
#   upstream's wsgi.py no longer has the names it relies on (check on upgrade);
# - pip itself, from both the base image's Python and the venv. Nothing runs it
#   once the image is built, and its vendored copies of msgpack, urllib3 and
#   setuptools (pkg_resources) carry HIGH CVEs that no pip release has fixed yet
#   (pip 26.3 still vendors setuptools 70.3.0; the base image's 26.2.2 also
#   vendors msgpack 1.1.2 and urllib3 2.7.0).
ARG BASE_IMAGE
FROM ${BASE_IMAGE}

COPY --chown=allsky:allsky --chmod=755 expire.sh /home/allsky/expire.sh

COPY --chown=allsky:allsky wsgi-logging.py /tmp/wsgi-logging.py
RUN f=/home/allsky/indi-allsky/indi_allsky/wsgi.py \
    && for name in 'LOG_HANDLER_SYSLOG = ' 'indi_allsky_logger = ' 'application = '; do \
         grep -q "^$name" "$f" || { echo "upstream $f changed: no '$name'" >&2; exit 1; }; \
       done \
    && cat /tmp/wsgi-logging.py >> "$f" \
    && rm /tmp/wsgi-logging.py

# Drop pip (see above). The venv's own msgpack, urllib3 and setuptools, which
# the app does use, are separate, current packages and stay.
USER root
RUN /home/allsky/venv/bin/python -m pip uninstall --yes --quiet pip \
    && /usr/local/bin/python3 -m pip uninstall --yes --quiet --root-user-action=ignore pip \
    && rm -f /usr/local/bin/pip /usr/local/bin/pip3 /usr/local/bin/pip3.13 \
    && ! /home/allsky/venv/bin/python -c 'import pip' 2>/dev/null \
    && ! /usr/local/bin/python3 -c 'import pip' 2>/dev/null
USER allsky

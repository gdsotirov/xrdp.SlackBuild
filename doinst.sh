config() {
  NEW="$1"
  OLD="$(dirname $NEW)/$(basename $NEW .new)"
  # If there's no config file by that name, mv it over:
  if [ ! -r $OLD ]; then
    mv $NEW $OLD
  elif [ "$(cat $OLD | md5sum)" = "$(cat $NEW | md5sum)" ]; then
    # toss the redundant copy
    rm $NEW
  fi
  # Otherwise, we leave the .new copy for the admin to consider...
}

# Keep same perms on rc.xrdp.new:
if [ -e etc/rc.d/rc.xrdp ]; then
  cp --archive etc/rc.d/rc.xrdp etc/rc.d/rc.xrdp.new.incoming
  cat etc/rc.d/rc.xrdp.new > etc/rc.d/rc.xrdp.new.incoming
  mv etc/rc.d/rc.xrdp.new.incoming etc/rc.d/rc.xrdp.new
fi

config etc/default/xrdp.new
config etc/pam.d/xrdp-sesman.new
config etc/rc.d/rc.xrdp.new
config etc/xrdp/km-00000405.ini.new
config etc/xrdp/km-00000406.ini.new
config etc/xrdp/km-00000407.ini.new
config etc/xrdp/km-00000409.ini.new
config etc/xrdp/km-0000040a.ini.new
config etc/xrdp/km-0000040b.ini.new
config etc/xrdp/km-0000040c.ini.new
config etc/xrdp/km-0000040e.ini.new
config etc/xrdp/km-00000410.ini.new
config etc/xrdp/km-00000411.ini.new
config etc/xrdp/km-00000412.ini.new
config etc/xrdp/km-00000414.ini.new
config etc/xrdp/km-00000415.ini.new
config etc/xrdp/km-00000416.ini.new
config etc/xrdp/km-00000419.ini.new
config etc/xrdp/km-0000041d.ini.new
config etc/xrdp/km-0000041f.ini.new
config etc/xrdp/km-00000424.ini.new
config etc/xrdp/km-00000426.ini.new
config etc/xrdp/km-00000807.ini.new
config etc/xrdp/km-00000809.ini.new
config etc/xrdp/km-0000080a.ini.new
config etc/xrdp/km-0000080c.ini.new
config etc/xrdp/km-00000813.ini.new
config etc/xrdp/km-00000816.ini.new
config etc/xrdp/km-0000100c.ini.new
config etc/xrdp/km-00010409.ini.new
config etc/xrdp/km-00010426.ini.new
config etc/xrdp/km-19360409.ini.new
config etc/xrdp/pulse/default.pa.new
config etc/xrdp/reconnectwm.sh.new
config etc/xrdp/sesman.ini.new
config etc/xrdp/startwm.sh.new
config etc/xrdp/xrdp.ini.new
config etc/xrdp/xrdp_keyboard.ini.new

# Generate security keys, certificate and key
# Based on keygen/Makefile.am
# See https://github.com/neutrinolabs/xrdp/blob/1c4e14415d923666ac60cb77c7e753ca24e0268d/keygen/Makefile.am#L20
umask 077 && \
if [ ! -f etc/xrdp/rsakeys.ini ]; then \
  /usr/bin/xrdp-keygen xrdp auto; \
fi && \
if [ ! -f etc/xrdp/cert.pem ]; then \
  /usr/bin/openssl req -x509 -newkey rsa:2048 -sha256 -nodes \
  -keyout etc/xrdp/key.pem -out etc/xrdp/cert.pem -days 365 \
  -subj /C=US/ST=CA/L=Sunnyvale/O=xrdp/CN=www.xrdp.org \
  -config /etc/ssl/openssl.cnf; \
fi

XRDP_ID=389
XRDP_GROUP=xrdp
XRDP_USER=xrdp

# Check and create xrdp system group
if ! getent group "${XRDP_GROUP}" >/dev/null 2>&1; then
  echo -n "Creating '${XRDP_GROUP}' system group (GID: ${XRDP_ID})... "
  groupadd --gid ${XRDP_ID} --system "${XRDP_GROUP}"
  if [ $? -eq 0 ]; then
    echo "Done."
  else
    echo "Fail!"
  fi
else
  xrdp_gid=$(id -g "${XRDP_GROUP}")
  echo -n "Group '${XRDP_GROUP}' already exists (GID: ${xrdp_gid}"
  if [ ${xrdp_gid} -ne ${XRDP_ID} ]; then
    echo -n ", expected ${XRDP_ID}"
  fi
  echo ")."
fi

# Check and create xrdp system user
if ! getent passwd ${XRDP_USER} >/dev/null 2>&1; then
  echo -n "Creating '${XRDP_USER}' system user (UID: ${XRDP_ID})... "
  useradd \
          --comment "xrdp daemon" \
          --gid "${XRDP_GROUP}" \
          --home-dir /usr/lib/xrdp \
          --no-create-home \
          --no-user-group \
          --shell /bin/false \
          --system \
          --uid ${XRDP_ID} \
          "${XRDP_USER}"
  if [ $? -eq 0 ]; then
    echo "Done."
  else
    echo "Fail!"
  fi
else
  xrdp_uid=$(id -u "${XRDP_USER}")
  echo -n "User '${XRDP_USER}' already exists (UID: ${xrdp_uid}"
  if [ ${xrdp_uid} -ne ${XRDP_ID} ]; then
    echo -n ", expected ${XRDP_ID}"
  fi
  echo ")."
fi

if [ ! -f /var/log/xrdp.log ]; then
  touch /var/log/xrdp.log
fi
# Adjust permissions
chgrp xrdp /etc/xrdp/key.pem
chmod 0600 /var/log/xrdp.log
chmod 0640 /etc/xrdp/key.pem
chmod 0644 /etc/xrdp/cert.pem
chown xrdp /etc/xrdp/rsakeys.ini
chown xrdp /var/log/xrdp.log
chown xrdp: /var/run/xrdp


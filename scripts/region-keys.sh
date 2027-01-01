#!/usr/bin/env bash
# مفاتيح المنصة لدى المزوّد الثاني (docs/runbooks/region-loss-ar.md): مغلّفة بشهادة عامة، ومفتاحها الخاص خارج السحابتين.
# من يملك المزوّدين معًا لا يفتحها، ومن يملك المفتاح الخاص وحده لا يملك ما يفتحه.
#
#   region-keys.sh new <مجلد>                          زوج جديد: recovery.crt وrecovery.key. مرة واحدة، على جهاز غير متصل
#   region-keys.sh wrap <recovery.crt>... < الأسرار     الأسرار من المدخل إلى المخرج مغلّفة. شهادتان: يفتحها أي من صاحبيهما
#   region-keys.sh unwrap <recovery.crt> <recovery.key> < المغلّف
set -euo pipefail

case "${1:-}" in
  new)
    umask 077
    openssl req -x509 -newkey rsa:4096 -sha256 -days 3650 -nodes -subj "/CN=edu-erp recovery" -keyout "${2:?}/recovery.key" -out "$2/recovery.crt" 2>/dev/null
    ;;
  wrap)
    shift
    recipients=()
    for certificate in "${@:?}"; do
      openssl x509 -checkend 2592000 -noout -in "$certificate" >/dev/null
      recipients+=(-recip "$certificate" -keyopt rsa_padding_mode:oaep -keyopt rsa_oaep_md:sha256)
    done
    openssl cms -encrypt -binary -aes-256-gcm -outform DER "${recipients[@]}"
    ;;
  unwrap)
    openssl cms -decrypt -binary -inform DER -recip "${2:?}" -inkey "${3:?}"
    ;;
  *) sed -n '2,8p' "$0"; exit 2 ;;
esac

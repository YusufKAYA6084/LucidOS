# LucidOS: show a brief status summary on interactive login
case $- in
	*i*) ;;
	*) return 0 2>/dev/null ;;
esac
if [ -x /usr/bin/lucid ] && [ -z "${LUCID_BANNER_SHOWN:-}" ]; then
	export LUCID_BANNER_SHOWN=1
	/usr/bin/lucid status --short 2>/dev/null
fi

// Makes every app link use the same address you used to open this page,
// so the links work at home (IP or .local) and away (Tailscale).
function fixLinks() {
  document.querySelectorAll('a[href^="http://homelab.local:"]').forEach(function (link) {
    var url = new URL(link.href);
    if (url.hostname !== window.location.hostname) {
      url.hostname = window.location.hostname;
      link.href = url.toString();
    }
  });
}
new MutationObserver(fixLinks).observe(document.documentElement, { childList: true, subtree: true });
fixLinks();

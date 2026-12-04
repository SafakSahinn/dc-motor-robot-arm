// Highlights the table-of-contents entry of the section currently on screen.
(function () {
  var links = Array.prototype.slice.call(document.querySelectorAll('nav.toc a[href^="#"]'));
  if (!links.length || !('IntersectionObserver' in window)) return;
  var byId = {};
  links.forEach(function (a) { byId[a.getAttribute('href').slice(1)] = a; });
  var targets = Object.keys(byId).map(function (id) { return document.getElementById(id); }).filter(Boolean);
  var visible = {};
  var obs = new IntersectionObserver(function (entries) {
    entries.forEach(function (e) { visible[e.target.id] = e.isIntersecting; });
    var current = null;
    for (var i = 0; i < targets.length; i++) {
      if (visible[targets[i].id]) { current = targets[i].id; break; }
    }
    if (!current) return;
    links.forEach(function (a) { a.classList.remove('active'); });
    byId[current].classList.add('active');
  }, { rootMargin: '-60px 0px -70% 0px' });
  targets.forEach(function (t) { obs.observe(t); });
})();

const UiIcons = {
  plus:'<path d="M12 5v14M5 12h14"/>',
  more:'<g fill="currentColor" stroke="none"><circle cx="4.5" cy="12" r="1.8"/><circle cx="12" cy="12" r="1.8"/><circle cx="19.5" cy="12" r="1.8"/></g>',
  close:'<path d="m6 6 12 12M6 18 18 6"/>',
  check:'<path d="m4.5 12 5 5 10-10.3"/>',
  done:'<circle cx="12" cy="12" r="9.3"/><path d="m7.8 12 2.9 2.9 5.7-5.8"/>',
  calendar:'<rect x="3" y="5" width="18" height="16" rx="3"/><path d="M7.5 3v4m9-4v4M3 10h18"/><rect x="7" y="13.1" width="3.8" height="3.8" rx=".6" fill="currentColor" stroke="none"/>',
  list:'<path d="M9 5.5h12M9 12h12M9 18.5h12"/><g fill="currentColor" stroke="none"><circle cx="4" cy="5.5" r="1.5"/><circle cx="4" cy="12" r="1.5"/><circle cx="4" cy="18.5" r="1.5"/></g>',
  bell:'<path d="M18.5 10c0-4.2-2.2-6.6-6.5-6.6S5.5 6.1 5.5 10v2c0 2-2.3 3.4-2.3 4.7 0 .7.7 1.1 1.7 1.1h14.2c1 0 1.7-.4 1.7-1.1 0-1.3-2.3-2.7-2.3-4.7zM9.8 20a2.6 2.6 0 0 0 4.4 0M12 3V2"/>',
  next:'<path d="m9 5 7 7-7 7"/>',
  back:'<path d="m15 4-8 8 8 8"/>',
  trash:'<path d="M3 6h18M9 6V3h6v3m-9 1 1 13q0 1 1.5 1h7q1.5 0 1.5-1l1-13M10 10v7m4-7v7"/>',
  undo:'<path d="M4 11V4m0 7h7M4 11a8 8 0 1 1 1.8 6"/>',
  help:'<circle cx="12" cy="12" r="9.5"/><path d="M9.3 9a2.8 2.8 0 1 1 4.3 2.4c-1.4.7-1.6 1.4-1.6 2.5m0 3h0"/>',
  info:'<circle cx="12" cy="12" r="9.3"/><path d="M12 11v5.5M12 7.5h.01"/>',
  play:'<rect x="2.5" y="4.5" width="19" height="15" rx="3"/><path d="m10 9 5 3-5 3Z"/>',
  clock:'<circle cx="12" cy="12" r="9.2"/><path d="M12 6v6l4 2"/>',
  pen:'<path d="m15 5 4 4M4 20l5-1L21 7a1.7 1.7 0 0 0 0-2l-2-2a1.7 1.7 0 0 0-2 0L5 15Z"/>',
};
function ico(name,size=22,stroke=1.85){
  return '<svg aria-hidden="true" class="ico ico-'+name+'" width="'+size+'" height="'+size+'" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="'+stroke+'" stroke-linecap="round" stroke-linejoin="round">'+UiIcons[name]+'</svg>';
}

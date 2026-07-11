# mogu Action Discovery Adaptation Notes

## Generic action discovery core change (2026-07-11)

The original BlackWidow-derived event hook covered many Vue 2 listeners, but
had several gaps that are visible on mogu:

- the `Document` wrapper built a delegated-listener record but never added it
  to `added_events`;
- `element.onclick = handler` and similar event-property assignments were not
  collected;
- listeners on elements created before DOM insertion caused the hook to invent
  MD5 ids, mutating application DOM and potentially colliding across repeated
  nodes;
- detached/replaced elements remained strongly referenced in the global array;
- click targets with no inner text, such as mogu's search icon, were removed by
  the semantic filter even when the listener itself had been collected;
- visibility filtering left the browser at the last scrolled candidate, which
  could hide a sticky header before the selected action was executed.

The core collector hooks `EventTarget.addEventListener` before application
scripts, stores listener metadata directly on elements through a private
`Symbol`, and reconstructs the candidate set from the currently connected DOM
on every sensor snapshot. It also scans native/inline event attributes, event
properties, open shadow roots, Vue 3/React metadata, jQuery delegated selectors,
and conservative delegated-event hints. It does not add attributes or ids to
the target DOM.

`YURA_ACTION_DISCOVERY_LOG=1` prints one structured `[ACTION-DISCOVERY]` line
per snapshot with raw counts by source, event type, and tag plus the final
post-filter count. See `smoke-test-2026-07-11-action-discovery.md` for the
no-LLM mogu evidence used before integrating the shared-core change.

# Nysera production variant intake

Verified binary upload: `1_neutral.png` (travel armor variant).

- PNG RGBA, 1199 x 1312 pixels
- 2464492 bytes
- SHA-256: `720ae47e5243acd224a7d967a489fe3bd056b3784ca46a1c17f801d68f34643b`

Upload the original bytes, not a screenshot or re-encoded preview. Verify with `sha256sum game/art/nysera/1_neutral.png` from repository root. The existing portrait loader discovers this path automatically. Validate Godot import, travel outfit toggle, neutral fallback and visual alignment before approving production use. The GitHub binary was retrieved and its SHA-256 and byte count matched the original. Runtime visual approval remains pending.

For articulated rigs, author separate aligned transparent layers with concealed overlap at joints; do not treat rectangular crops of the flattened portrait as completed rig assets.

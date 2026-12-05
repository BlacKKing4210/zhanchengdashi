# Animal motion and skeleton inspection

Baseline d51ab4a on codex/approved-art-20261205. The producer asked to check the actual body part separation, improve unnatural motion and make the skeletons visible. The project RAG receipt for REQ-20261205-ANIMAL-RIG-NATURAL is READY. The source roster, current portraits, editable Rigby2D works and runtime pose assets are authoritative. The previous build discarded its temporary AutoRig layer masks and bound a single portrait mesh per character.

Codex-primary owns the change. Art owns the skeletal generator, editable rigs and runtime data. The inspection viewer owns the offline controls and official joint-track sampler. Local verification will check part count, neutral reconstruction, matched sample coordinates, meaningful motion and actual player access. The comparison tool is outside gameplay. Previous signed builds stay individually identifiable.

## Revised sample scope

The producer narrowed the work to exactly ten characters for review. The sample covers rabbit, mouse, sparrow, frog, chicken, pigeon, hamster, cat, dog and dolphin. It uses the approved portraits and allows small silhouette changes to complete covered anatomy. Rabbit and dolphin have complete layered SVG paint sources. The other eight retain their original pixels where visible and use individually authored limb outlines and underpainting. Each character has idle, move, attack, reveal and celebrate. Review artifacts belong only in `output/animal_parts_sample`; the production rigs, four-action comparison page and packages stay at the previous revision during this review.

The reviewer can open `output/animal_parts_sample/index.html` offline, switch or scrub all ten actions together, and inspect a single character's parts and skeletal joints. The editable Rigby projects are in the adjacent `rigs` directory. To regenerate the samples, call `node tools/animal_rigs/build_parts_sample.mjs <Rigby2D SDK path>`, then `python tools/animal_rigs/build_parts_sample.py <Rigby2D SDK path>`. The builder needs PIL, NumPy, and the Sharp module for Node. The individual anatomical layers are PNG attachments in each Rigby project. The browser sampler checks baked mesh vertices against the official Rigby pose evaluation at every exported animation frame.

## Frozen review

The ten work files contain 68 separately painted attachments, 168 bones and 50 animation clips. Every attachment has nonempty pixels and all five clips were sampled back from each work file. The rabbit's nine pieces include both ears, both feet, two complete arms, its head, its torso and the separate carrot. During the celebration the carrot's centre rises 253 source pixels, makes a full turn and lands at its starting grip. The dolphin has a separate tail stalk and tail fin. The fin follows the stalk by approximately 85 ms at the celebration peak.

The browser review covered all character/clip selections and individual pieces, bone picking, display of parents, exploded view, 390-pixel mobile layout, WebGL and software rendering. The resulting single-page HTML has SHA256 `d3ec70799ba5411d4ba02b9ef8d741a4e258121284693462e03b7e5df5827564`. The rabbit and dolphin contact sheet in the same directory is rendered from the sample's pose data.

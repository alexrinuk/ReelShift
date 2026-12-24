// Local examples for the H3 Director. They illustrate prompt wording; no model calls.
(() => {
  'use strict';
  const example=(meaning,sample,kind='Example prompt')=>({meaning,sample,kind});
  const option=(title,choices)=>({title,choices});
  const field=(title,meaning,sample,kind)=>({title,...example(meaning,sample,kind)});
  const definitions={
    preset:option('Starting point',{
      '':example('No preset is selected. Build your own sequence or choose New draft to start over.','Create a continuous shot of a person walking toward a window.'),
      static:example('One stationary camera beat. Use this for movement of a person or object without changing framing.','The dancer raises one arm and turns their torso. The camera stays completely locked off.'),
      fpv:example('A forward-moving point-of-view shot with a gradual start, travel and stop. Edit the path and destination.','Fly physically forward through the doorway, continue across the studio and gently stop near the mirror. Maintain a fixed focal length and elevation.'),
      three:example('Three references: opening pose, movement direction and final pose. The middle image guides motion instead of becoming a separate shot.','Begin on <Picture 1>. Follow the arm movement indicated by <Picture 2>. Finish in the pose and framing of <Picture 3>.'),
      two:example('Use an opening and final reference, then describe how to connect them.','Start on <Picture 1>. The person walks naturally toward the window and settles into <Picture 2>.')
    }),
    role:option('Reference role',{
      '':example('Tell the model how to interpret this picture rather than treating all pictures alike.','Use <Picture 2> as the reference for the person’s outfit.'),
      'Opening frame':example('The desired first frame. Use only one opening frame.', 'Begin on <Picture 1>, matching its framing, pose and composition.'),
      'Movement guide':example('Shows how a subject or camera moves. It guides a chosen beat; it is not a separate shot.', 'Use <Picture 2> to guide the direction of the arm and torso movement, not as a cut.'),
      'Final frame':example('The desired end frame or composition. Use only one final frame.', 'End on <Picture 3>, settling into its final pose and framing.'),
      'Character identity':example('The face, hair and recognizable appearance of a person.', 'Use <Picture 2> to preserve the person’s identity, facial features and hairstyle throughout.'),
      Wardrobe:example('Clothes, colors, fabrics and accessories to retain or match.', 'Use <Picture 2> as the wardrobe reference; preserve the linen robe and head covering.'),
      Prop:example('An object whose appearance or shape matters to the shot.', 'Use <Picture 2> as the reference for the wooden chair; retain its design and proportions.'),
      Location:example('The environment and architectural layout, not necessarily the exact opening frame.', 'Use <Picture 2> for the coastal courtyard, walls, palm trees and spatial layout.'),
      Composition:example('The arrangement of visible objects and subjects within the frame.', 'Match the composition of <Picture 2>: the subject on the right and the doorway on the left.'),
      'Visual style':example('A softer reference for photographic treatment, color or mood, not exact object placement.', 'Use <Picture 2> for natural daylight, realistic textures and neutral color.'),
      'Other reference':example('A custom role. Explain exactly what the model should take from the image.', 'Use <Picture 2> only as a reference for the shape of the window frame.')
    }),
    'ref-beat':option('Motion guide timing',{
      '':example('Applies the movement guide during the middle beat of the planned sequence.','During the middle beat, follow the movement direction in <Picture 2> without cutting to it.'),
      '*':example('Applies the movement guide during the selected beat.','During this beat, follow the arm path illustrated by <Picture 2>, without a separate cut.')
    }),
    move:option('Camera move',{
      hold:example('The physical camera position and orientation stay fixed. Describe the subject action below instead of adding a camera path.','Hold the camera position and orientation as the dancer slowly raises their arm.'),
      fpv:example('Physical forward travel through the environment, like an unobstructed first-person flying camera. This is not a zoom.','Fly forward over the courtyard, through the open doorway and toward the garden.'),
      forward:example('Translate the camera toward a subject or destination. Perspective changes naturally as you approach.','Dolly physically forward at a steady speed toward the person standing by the window.'),
      backward:example('Translate the camera away from a target. This reveals more of the environment without changing focal length.','Dolly backward from the entrance to reveal the surrounding courtyard and palm trees.'),
      left:example('Move the entire camera sideways to the left, rather than rotating it.','Truck left past the row of columns, keeping the viewing direction unchanged.'),
      right:example('Move the entire camera sideways to the right, rather than rotating it.','Truck right along the studio mirror while maintaining the same camera height.'),
      follow:example('Travel behind a moving subject so the camera follows their path.','Track behind the person as they walk toward the open door at their walking speed.'),
      alongside:example('Travel parallel to a moving subject, keeping pace beside them.','Track alongside the person walking down the corridor, maintaining a consistent distance.'),
      panLeft:example('Rotate the camera horizontally to the left from its existing position. No sideways translation.','Pan smoothly left from the window to reveal the person beside it.'),
      panRight:example('Rotate the camera horizontally to the right from its existing position. No sideways translation.','Pan slowly right from the courtyard entrance to the palm grove.'),
      tiltUp:example('Angle the camera upward while keeping its physical height unchanged.','Tilt upward from the person’s torso to reveal the ceiling and upper window.'),
      tiltDown:example('Angle the camera downward, without physically lowering it.','Tilt down from the subject’s face to their hands resting on the table.'),
      craneUp:example('Physically raise the camera to a higher viewpoint. Turn off the constant-elevation lock.','Crane upward above the courtyard wall, revealing the rooftops beyond.'),
      craneDown:example('Physically lower the camera to a lower viewpoint. Turn off the constant-elevation lock.','Crane down from the rooftop viewpoint toward the courtyard entrance.'),
      orbitLeft:example('Move along an arc around a subject toward the left, typically adjusting heading to keep the subject in view.','Orbit left around the seated subject while keeping them centered and maintaining a consistent distance.'),
      orbitRight:example('Move along an arc around a subject toward the right, typically adjusting heading to keep the subject in view.','Orbit right around the subject at a steady speed, revealing the space behind them.'),
      zoomIn:example('Change focal length to enlarge the subject without physically moving the camera. Disable the fixed-focal-length constraint first.','Optically zoom in slowly on the person’s face while holding the camera in place.'),
      zoomOut:example('Change focal length to widen the view without physically moving the camera. Disable the fixed-focal-length constraint first.','Optically zoom out from the doorway to reveal the entire building.')
    }),
    speed:option('Speed / transition',{
      steady:example('Maintain a constant rate of movement throughout the beat.','Fly toward the sea at a constant speed.'),
      slow:example('Use gentle, restrained motion rather than a specific numeric velocity.','Dolly slowly and smoothly toward the open doorway.'),
      fast:example('Travel quickly but keep motion controlled and continuous.','Move quickly through the corridor with smooth, stable camera motion.'),
      easeIn:example('Start slower, then gradually increase speed.','Begin the forward flight slowly, gradually accelerating toward the courtyard.'),
      easeOut:example('Begin faster, then progressively reduce speed; a complete stop is not required.','Dolly forward, gradually decelerating as the camera approaches the window.'),
      easeBoth:example('Start gently, accelerate, then slow down again within the same beat.','Begin moving slowly, accelerate through the open doorway, then ease into the final position.'),
      stop:example('Reduce movement to zero by the end of the beat. Useful just before a final frame.','Decelerate smoothly to a complete stop at the final composition.')
    }),
    elevation:option('Elevation',{
      auto:example('Let the selected camera move determine whether the height changes. This adds no independent elevation instruction.','Crane upward to reveal the rooftop.'),
      level:example('Keep physical camera height constant throughout this beat. Tilting the view is still possible.','Keep the camera at its current elevation throughout this beat, without ascending or descending.'),
      rise:example('Increase physical camera height during this beat. Do not use with a downward move or constant-elevation lock.','Fly forward while gradually rising above the low courtyard wall.'),
      descend:example('Decrease physical camera height during this beat. Do not use with an upward move or constant-elevation lock.','Move forward while gradually descending toward the courtyard.')
    }),
    rotation:option('Additional rotation',{
      auto:example('Let the chosen camera move determine the view orientation. No extra turn, pitch or roll is added.','Track alongside the walking subject.'),
      fixed:example('Keep horizontal heading and upward/downward viewing angle unchanged. Physical motion can still occur.','Dolly forward while keeping heading and pitch fixed.'),
      yawLeft:example('Turn the viewing direction horizontally left during the beat.','Fly forward while gently turning left toward the doorway.'),
      yawRight:example('Turn the viewing direction horizontally right during the beat.','Move forward while turning right to face the sea.'),
      pitchUp:example('Angle the view upward without necessarily lifting the camera.','Dolly forward while pitching the camera upward toward the top window.'),
      pitchDown:example('Angle the view downward without necessarily lowering the camera.','Fly forward at constant elevation while pitching the view down toward the courtyard.'),
      bankLeft:example('Roll the camera left so the horizon tilts. Disable the level-horizon constraint first.','Bank gently left during the turn, tilting the horizon.'),
      bankRight:example('Roll the camera right so the horizon tilts. Disable the level-horizon constraint first.','Bank gently right as the camera rounds the corner.')
    }),
    fps:option('Frame-rate estimate',Object.fromEntries([16,24,25,30,60].map(fps=>[String(fps),example('Used only to estimate frames from the timeline duration. Confirm the actual permitted frame count and frame rate in Draw Things.','A 3-second clip × '+fps+' fps ≈ '+(3*fps)+' frames.','Example estimate')]))),
    format:option('Prompt format',{
      text:example('A readable natural-language prompt with reference roles, constraints and chronological instructions.','Create a 4-second continuous video. Begin on <Picture 1>. Dolly forward slowly toward the window. End on <Picture 2>.'),
      full:example('The same instruction expressed as named H3 reference-prompt sections. It is still text, not a different model setting.','subject_definitions: <Picture 1> — opening frame.\nsummary: Create a 4-second continuous video.\ndetailed_description: 0–4 s: Move forward toward the doorway.','Example structure')
    }),
    outcome:option('Run outcome',{
      'Not evaluated':example('Use when you have not reviewed the generated result yet. This is history metadata, not part of the prompt.','Generated; still need to check the ending.','Example note'),
      Successful:example('The result met your intention sufficiently. Save the original prompt for reuse.','Camera stayed fixed; final pose and identity match the references.','Example note'),
      'Needs work':example('Something needs correcting. Choose the relevant feedback tags and save the tested prompt before applying fixes.','The camera unexpectedly zoomed in halfway through.','Example note')
    }),
    'global:style':field('Shot / style','Describe the type of shot and photographic look; reserve motion details for the timeline.','Realistic FPV documentary footage, natural daylight and a neutral color balance.'),
    'global:lockCamera':field('Lock camera completely','Locks physical position, orientation, focal length and framing throughout the shot. Use only with hold-position beats.','The camera remains completely locked off; no pan, tilt, translation or zoom.'),
    'global:lockLens':field('Fixed focal length / no optical zoom','Prevents zooming while allowing physical camera movement. Apparent size can still change because the camera travels closer or farther.','Keep the focal length fixed throughout. No optical or digital zoom; move physically through the scene.'),
    'global:lockHeight':field('Constant camera elevation','Keeps the camera at its starting physical height, independently of its heading or tilt.','Maintain exactly the starting camera elevation throughout, with no ascent or descent.'),
    'global:lockHorizon':field('Level horizon / no roll','Prevents banking or rolling the horizon. Horizontal turns and downward/upward tilts may still occur.','Keep the horizon level throughout with no camera roll.'),
    'global:preservation':field('Additional preservation / adjustments','Describe any extra invariant or permitted movement not covered by the preset checkboxes.','Keep the same walls, windows and furniture. Only the person and the moving curtains change.'),
    'global:sound':field('Sound direction','Optional soundscape guidance. A video-only workflow may not generate audio.','No music; only quiet room ambience and natural footsteps.'),
    'ref:detail':field('Reference details','Specify the purpose or most important features of this particular picture. Use the actual Picture number in the generated prompt.','The person’s arm turning outward, showing the direction of the movement.','Example field text'),
    'ref:keep':field('Keep from this image','Name particular details to preserve from this reference instead of demanding that the entire picture remain unchanged.','Facial features, hairstyle, outfit and proportions.','Example field text'),
    'beat:seconds':field('Duration','Set how long this beat should last. The timeline adds the beat durations; use actual supported frame counts in Draw Things.','1.5 seconds for the reach, then 1.5 seconds for the return.','Example timing'),
    'beat:path':field('Camera path / destination','Describe the physical route or target for a moving camera. Use precise landmarks and consistent direction.','Through the upper middle window, into the studio, toward the final viewpoint.','Example field text'),
    'beat:action':field('Subject action / expressions / interaction','Describe movement and reactions in chronological order. Be specific about which subject moves and what remains still.','The dancer turns their torso gently to the left, raises their right arm, then settles into the final pose.','Example field text'),
    'notes':field('Notes','Record what you observed in a tested generation. Notes stay in local history, not in the generated prompt.','The right hand changed shape during the last second; the background stayed stable.','Example note')
  };
  const preserves={
    'Identity and facial features':example('Maintain the same recognizable person as the references.','Maintain the subject’s identity and facial features throughout the shot.'),
    'Wardrobe and accessories':example('Keep the existing clothes, shoes and accessories consistent.','Preserve the person’s outfit, fabric, colors and accessories without changing them.'),
    'Body proportions and anatomy':example('Keep the body shape and anatomy consistent while permitting the described natural movement.','Maintain natural body proportions, coherent anatomy and consistent hands throughout.'),
    'Environment geometry and layout':example('Protect the spatial arrangement, architecture and environment while allowing camera movement.','Keep the windows, walls, mirrors and furniture in their original positions.'),
    'Natural lighting and color':example('Avoid unintended changes in exposure, color balance or the lighting direction.','Maintain the reference’s natural daylight, neutral color balance and realistic exposure.'),
    'Existing objects and their appearance':example('Maintain existing items, shapes, materials and appearance unless a deliberate change is described.','Keep the chairs, door and other visible objects unchanged; do not introduce new objects.')
  };
  const issues={
    'Unwanted zoom':example('Use if the framing changes because of undesired zoom. The suggested fix can lock focal length when no optical zoom is selected.','Keep focal length fixed; do not zoom in or out.'),
    'Identity drift':example('Use if the person stops looking like the reference.','Maintain the same face, identity and facial features throughout.'),
    'Wrong direction':example('Use when the camera or subject moves in the wrong direction. Review and clarify the intended route manually.','Move physically forward through the doorway, not backward or sideways.'),
    'Ignored end frame':example('Use when the result does not settle into the intended final reference. Assign a Final frame first.','The final image is the endpoint, not merely a style reference. End on <Picture 3>.'),
    'Unwanted movement':example('Use if the camera or objects move unexpectedly. Review the affected element and clarify its constraints manually.','Only the subject’s right arm moves. Keep the camera and all other joints still.'),
    'Morphing':example('Use when shapes, bodies or objects warp between frames.','Maintain coherent anatomy and scene geometry, with continuous natural motion and no morphing.'),
    'Poor realism':example('Use if the result looks artificial, illustrated, or physically implausible.','Render natural photographic footage with lifelike colors, stable detail and believable physics.')
  };
  for(const [key,data] of Object.entries(preserves)) definitions['preserve:'+key]={title:key,...data};
  for(const [key,data] of Object.entries(issues)) definitions['issue:'+key]={title:key,...data};
  function get(key,value){
    const def=definitions[key];if(!def)return null;
    if(!def.choices)return def;
    const selected=Object.hasOwn(def.choices,value)?def.choices[value]:def.choices['*'];
    return selected?{title:def.title,...selected}:null;
  }
  globalThis.ReelShiftDirectorHelp={definitions,get};
})();

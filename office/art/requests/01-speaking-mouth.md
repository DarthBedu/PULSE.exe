# Request 01: Speaking mouth (3 frames)
Status: waiting for art
Reference to attach in Gemini: the **neutral** frame (top-left picture of `pulse_portrait.png`)
Save results into `office\art\incoming\` as: `mouth-closed.png`, `mouth-half.png`, `mouth-open.png`

## Prompt (paste into Gemini)
Use the attached portrait of IRIS as the exact reference. Keep the face shape, skin tone, hair, outline, lighting, head angle, framing and canvas size identical. Keep her mole under her left eye. Her eyes stay calm and open, exactly as in the reference. Change ONLY the mouth.

Draw three mouth shapes for talking:
- **mouth-closed:** lips gently together, relaxed, a slight neutral line.
- **mouth-half:** lips slightly parted, a small dark gap, no teeth showing.
- **mouth-open:** a natural "ah" shape, mouth open about the height of her lower lip, a hint of upper teeth and tongue, not exaggerated.

The lips must stay in the same position and size on her face across all three, so the frames can be swapped without the face jumping. Same line weight and soft shading as the reference. Flat magenta (#FF00FF) background, no text, no border, no extra shadow. One PNG per frame at the reference resolution.

## Claude's checklist when it arrives
- Same size and skin tone as neutral; mouth in the same place in all three.
- Add to `tools\build_portrait6.py` as mouth-only pieces, rebuild the sheet, then use them while she talks.

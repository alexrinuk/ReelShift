"""
face_swap_worker.py

Does two jobs for Frame Bench, chosen with --mode:

  --mode detect   Looks at one image, finds every face in it, and prints
                   a JSON list back — each entry has the face's position
                   ("bbox") and a small thumbnail crop of just that face.
                   Frame Bench uses this to show you a "which face?" picker
                   when there's more than one.

  --mode swap      Takes a "source face" photo and a "target image", and
                   pastes the source face onto the target. If --face-bbox
                   is given, only the face at that position gets replaced;
                   otherwise every detected face in the target gets swapped.

Usage examples (for testing directly from a terminal):
    python3 face_swap_worker.py --mode detect --target path/to/frame.png

    python3 face_swap_worker.py --mode swap --source path/to/face.jpg \
        --target path/to/frame.png --output path/to/result.png \
        --face-bbox "120,45,260,210"

On success, --mode swap prints the output path to stdout; --mode detect
prints a JSON object to stdout. On failure, both print an error message
to stderr and exit with a non-zero code, so the calling JavaScript code
can detect success/failure just by checking the exit code.
"""

import argparse
import base64
import json
import os
import sys

import cv2
import insightface
from insightface.app import FaceAnalysis

# Where we told Daniel to place the downloaded model file. Resolved here
# (rather than left as a bare filename) so the script finds it no matter
# what folder it's launched from — Electron apps don't always launch with
# the working directory you'd expect.
DEFAULT_MODEL_PATH = os.path.expanduser("~/.insightface/models/inswapper_128.onnx")


def parse_args():
    parser = argparse.ArgumentParser(description="Detect faces in, or swap a face into, a still image.")
    parser.add_argument("--mode", choices=["detect", "swap"], default="swap")
    parser.add_argument("--target", required=True, help="Path to the image to look at / swap into")
    parser.add_argument("--source", help="Path to the image containing the face to use (required for --mode swap)")
    parser.add_argument("--output", help="Where to save the resulting image (required for --mode swap)")
    parser.add_argument(
        "--model",
        default=DEFAULT_MODEL_PATH,
        help="Full path to the face-swap model file (see README for download instructions)",
    )
    parser.add_argument(
        "--face-bbox",
        help="'x1,y1,x2,y2' of the one face in --target to replace (from --mode detect's output). "
        "If omitted, every detected face in the target is swapped.",
    )
    return parser.parse_args()


def load_image(path, label):
    img = cv2.imread(path)
    if img is None:
        print(f"Could not read {label} image at: {path}", file=sys.stderr)
        sys.exit(1)
    return img


def build_face_analyzer():
    # FaceAnalysis finds and measures faces in an image (location, landmarks).
    # "buffalo_l" is the standard detection model bundle insightface ships;
    # it downloads automatically the first time this runs (needs internet once).
    analyzer = FaceAnalysis(name="buffalo_l")
    analyzer.prepare(ctx_id=0, det_size=(640, 640))
    return analyzer


def bbox_center(bbox):
    x1, y1, x2, y2 = bbox
    return ((x1 + x2) / 2, (y1 + y2) / 2)


def run_detect(args):
    analyzer = build_face_analyzer()
    target_img = load_image(args.target, "target")
    faces = analyzer.get(target_img)

    results = []
    for i, face in enumerate(faces):
        x1, y1, x2, y2 = [int(v) for v in face.bbox]
        # Clamp the crop to the image bounds in case the detected box runs slightly off-edge.
        cx1, cy1 = max(0, x1), max(0, y1)
        cx2, cy2 = min(target_img.shape[1], x2), min(target_img.shape[0], y2)
        crop = target_img[cy1:cy2, cx1:cx2]

        thumbnail_b64 = ""
        if crop.size > 0:
            ok, buf = cv2.imencode(".jpg", crop)
            if ok:
                thumbnail_b64 = base64.b64encode(buf).decode("ascii")

        results.append({
            "index": i,
            "bbox": [x1, y1, x2, y2],
            "thumbnail": thumbnail_b64,
        })

    print(json.dumps({"faces": results}))


def run_swap(args):
    if not args.source or not args.output:
        print("--source and --output are required for --mode swap.", file=sys.stderr)
        sys.exit(1)

    analyzer = build_face_analyzer()

    # The actual swap model. This one is NOT auto-downloaded — see README
    # for where to get inswapper_128.onnx and where to place it.
    try:
        swapper = insightface.model_zoo.get_model(args.model, download=False, download_zip=False)
    except Exception as exc:
        print(
            f"Could not load the face-swap model at '{args.model}': {exc}\n"
            f"Make sure inswapper_128.onnx has been downloaded and placed at that exact path.",
            file=sys.stderr,
        )
        sys.exit(1)

    source_img = load_image(args.source, "source")
    target_img = load_image(args.target, "target")

    source_faces = analyzer.get(source_img)
    target_faces = analyzer.get(target_img)

    if not source_faces:
        print("No face detected in the source image.", file=sys.stderr)
        sys.exit(1)
    if not target_faces:
        print("No face detected in the target image.", file=sys.stderr)
        sys.exit(1)

    # Use the largest/first detected face in the source photo as the identity to paste in.
    source_face = source_faces[0]

    faces_to_swap = target_faces
    if args.face_bbox:
        try:
            wanted_bbox = [float(v) for v in args.face_bbox.split(",")]
            if len(wanted_bbox) != 4:
                raise ValueError
        except ValueError:
            print("Invalid --face-bbox value; expected 'x1,y1,x2,y2'.", file=sys.stderr)
            sys.exit(1)

        wanted_center = bbox_center(wanted_bbox)

        def distance_to_wanted(face):
            fx, fy = bbox_center(face.bbox)
            return (fx - wanted_center[0]) ** 2 + (fy - wanted_center[1]) ** 2

        # Re-detecting can shift pixel-perfect coordinates by a hair, so match
        # to the closest detected face rather than requiring an exact bbox match.
        closest_face = min(target_faces, key=distance_to_wanted)
        faces_to_swap = [closest_face]

    result = target_img.copy()
    for face in faces_to_swap:
        result = swapper.get(result, face, source_face, paste_back=True)

    ok = cv2.imwrite(args.output, result)
    if not ok:
        print(f"Failed to write output image to: {args.output}", file=sys.stderr)
        sys.exit(1)

    # Printed to stdout so the Node/Electron side can read exactly where the result went.
    print(args.output)


def main():
    args = parse_args()
    if args.mode == "detect":
        run_detect(args)
    else:
        run_swap(args)


if __name__ == "__main__":
    main()

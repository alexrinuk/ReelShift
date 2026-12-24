"""Run one local model session for a ReelShift face swap or batch."""
import base64
import contextlib
import json
import sys

import cv2
import numpy as np
import onnxruntime

from face_swap_worker import DEFAULT_MODEL_PATH, FaceAnalysis, insightface


def load_models():
    providers = ["CPUExecutionProvider"]
    if "CoreMLExecutionProvider" in onnxruntime.get_available_providers():
        providers.insert(0, "CoreMLExecutionProvider")

    while True:
        try:
            analyzer = FaceAnalysis(name="buffalo_l", allowed_modules=["detection", "recognition"], providers=providers)
            analyzer.prepare(ctx_id=0 if len(providers) > 1 else -1, det_size=(640, 640))
            swapper = insightface.model_zoo.get_model(DEFAULT_MODEL_PATH, download=False, download_zip=False,
                                                       providers=providers)
            if swapper is None:
                raise RuntimeError(f"Face swap model is missing or could not be loaded at {DEFAULT_MODEL_PATH}.")
            return analyzer, swapper
        except Exception as error:
            if len(providers) == 1:
                raise
            print(f"CoreML initialization failed, using CPU: {error}", file=sys.stderr)
            providers.pop(0)


def decode(url):
    buffer = base64.b64decode(url.split(",", 1)[1])
    image = cv2.imdecode(np.frombuffer(buffer, dtype=np.uint8), cv2.IMREAD_COLOR)
    if image is None:
        raise ValueError("Could not read the face image. Try a PNG or JPEG.")
    return image


def encode(image, extension):
    ok, data = cv2.imencode(extension, image)
    if not ok:
        raise ValueError("Could not encode the face image.")
    mime = "png" if extension == ".png" else "jpeg"
    return f"data:image/{mime};base64," + base64.b64encode(data).decode("ascii")


def thumbnails(image, faces):
    height, width = image.shape[:2]
    result = []
    for index, face in enumerate(faces):
        x1, y1, x2, y2 = (int(value) for value in face.bbox)
        crop = image[max(0, y1):min(height, y2), max(0, x1):min(width, x2)]
        thumbnail = None
        if crop.size:
            scale = min(1, 160 / max(crop.shape[:2]))
            size = (max(1, round(crop.shape[1] * scale)), max(1, round(crop.shape[0] * scale)))
            thumbnail = encode(cv2.resize(crop, size, interpolation=cv2.INTER_AREA), ".jpg")
        result.append(dict(index=index, thumbnailDataURL=thumbnail))
    return result


def match_identity(anchor, faces):
    scores = sorted(
        ((float(anchor @ face.normed_embedding), index)
         for index, face in enumerate(faces) if face.normed_embedding is not None),
        reverse=True,
    )
    if not scores or scores[0][0] < 0.45:
        return None
    if len(scores) > 1 and scores[0][0] - scores[1][0] < 0.08:
        return None
    return scores[0][1]


def blend(swapper, image, target, source, strength, softness):
    strength = np.clip(float(strength), 0, 100) / 100
    if strength == 0:
        return image
    patch, transform = swapper.get(image, target, source, paste_back=False)
    height, width = patch.shape[:2]
    margin = max(2, round(min(width, height) * 0.1))
    mask = np.zeros((height, width), dtype=np.float32)
    mask[margin:-margin, margin:-margin] = 1
    sigma = np.clip(float(softness), 0, 100) * margin / 160
    if sigma:
        mask = cv2.GaussianBlur(mask, (0, 0), sigma, borderType=cv2.BORDER_CONSTANT)
    transform = cv2.invertAffineTransform(transform)
    size = image.shape[1], image.shape[0]
    patch = cv2.warpAffine(patch, transform, size)
    alpha = cv2.warpAffine(mask, transform, size)[:, :, None] * strength
    return np.rint(image + alpha * (patch.astype(np.float32) - image)).astype(np.uint8)


class Session:
    def __init__(self):
        self.analyzer, self.swapper = load_models()
        self.source_faces = []
        self.source = None
        self.anchor = None
        self.frame = None
        self.faces = []

    def handle(self, request):
        command = request["command"]
        if command == "source":
            image = decode(request["image"])
            self.source_faces = self.analyzer.get(image)
            return thumbnails(image, self.source_faces)
        if command == "select-source":
            self.source = self.source_faces[request["index"]]
            self.source_faces = []
            return True
        if command == "frame":
            self.frame = decode(request["image"])
            self.faces = self.analyzer.get(self.frame)
            if self.anchor is None:
                return dict(faces=thumbnails(self.frame, self.faces), index=None)
            return dict(index=match_identity(self.anchor, self.faces), facesFound=bool(self.faces))
        if command == "lock":
            self.anchor = self.faces[request["index"]].normed_embedding
            if self.anchor is None:
                raise ValueError("Choose a clearer frame to lock onto the target face.")
            return True
        if command == "swap":
            result = blend(self.swapper, self.frame, self.faces[request["index"]], self.source,
                           request["strength"], request["softness"])
            return encode(result, ".png")
        raise ValueError("Unknown face swap command.")


def main():
    session = None
    for line in sys.stdin:
        try:
            with contextlib.redirect_stdout(sys.stderr):
                if session is None:
                    session = Session()
                result = session.handle(json.loads(line))
            print(json.dumps(dict(result=result)), flush=True)
        except Exception as error:
            print(json.dumps(dict(error=str(error))), flush=True)


if __name__ == "__main__":
    main()

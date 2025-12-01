# main.py
import io
import os
from fastapi import FastAPI, File, UploadFile
from fastapi.middleware.cors import CORSMiddleware
from PIL import Image
import numpy as np
import tensorflow as tf
from typing import Dict

APP_ROOT = os.path.dirname(__file__)
MODEL_PATH = os.path.join(APP_ROOT, "model", "ResNet50_final.tflite")
LABELS_PATH = os.path.join(APP_ROOT, "model", "labels.txt")

app = FastAPI(title="DeepGoat Prediction API")

# Allow requests from devices (adjust origins for production)
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Load labels
def load_labels(path: str):
    with open(path, "r", encoding="utf-8") as f:
        labels = [line.strip() for line in f.readlines() if line.strip()]
    return labels

labels = load_labels(LABELS_PATH)

# Map labels to medicine suggestions (edit as you want)
MEDICINES = {
    'Anthrax': 'Penicillin or Ciprofloxacin; isolate infected animals and vaccinate the rest.',
    'FootRot': 'Zinc sulfate or copper sulfate foot bath; keep area dry and clean.',
    'PPR': 'Supportive therapy; antibiotics for secondary infection.',
    'Enterotoxemia': 'Use antitoxin and maintain proper vaccination.',
    'Mange': 'Apply ivermectin or topical acaricides.',
    'Healthy': 'No disease detected.',
}

# Load TFLite interpreter globally
print("Loading TFLite model... (this may take a few seconds)")
interpreter = tf.lite.Interpreter(model_path=MODEL_PATH)
interpreter.allocate_tensors()
input_details = interpreter.get_input_details()
output_details = interpreter.get_output_details()
print("Model loaded.")
print("Input details:", input_details)
print("Output details:", output_details)

def preprocess_image(image: Image.Image, target_size=(224,224)):
    # Resize
    img = image.resize(target_size)
    img = img.convert("RGB")
    arr = np.array(img).astype(np.float32)

    # Most ResNet TFLite models expect inputs in range [-1,1] or [0,1].
    # We'll try normalized to [-1,1] first (adjust if your model expects different)
    arr = (arr - 127.5) / 127.5  # -> [-1,1]
    arr = np.expand_dims(arr, axis=0)  # shape: (1,H,W,3)
    return arr

def run_tflite_inference(input_data: np.ndarray) -> np.ndarray:
    # Get input index and set tensor
    input_index = input_details[0]['index']
    interpreter.set_tensor(input_index, input_data)
    interpreter.invoke()
    # Get output
    output_index = output_details[0]['index']
    output_data = interpreter.get_tensor(output_index)
    return output_data

@app.post("/predict")
async def predict(file: UploadFile = File(...)) -> Dict:
    try:
        contents = await file.read()
        image = Image.open(io.BytesIO(contents)).convert("RGB")
    except Exception as e:
        return {"error": "Invalid image", "details": str(e)}

    # Preprocess
    target_dim = (224, 224)  # CHANGE if your model expects different size
    input_data = preprocess_image(image, target_size=target_dim)

    # Run inference
    try:
        preds = run_tflite_inference(input_data)
    except Exception as e:
        return {"error": "Model inference failed", "details": str(e)}

    # preds shape depends on model: often (1, num_classes)
    preds = np.squeeze(preds)

    # If model outputs logits, run softmax
    try:
        probs = np.exp(preds) / np.sum(np.exp(preds))
    except:
        # fallback if already probabilities
        probs = preds
        probs = probs / np.sum(probs)

    top_idx = int(np.argmax(probs))
    confidence = float(probs[top_idx])

    label = labels[top_idx] if top_idx < len(labels) else str(top_idx)
    medicine = MEDICINES.get(label, "Consult a veterinarian.")

    return {
        "disease": label,
        "confidence": round(confidence, 4),
        "medicine": medicine
    }

# quick health check
@app.get("/health")
async def health():
    return {"status": "ok"}

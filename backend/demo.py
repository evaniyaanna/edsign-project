import cv2
import numpy as np
import mediapipe as mp
from tensorflow.keras.models import load_model
from collections import deque

# 1. Setup
model = load_model('custom_sign_model.keras')
classes = ['bird', 'happy', 'cry', 'good_afternoon', 'good_morning']
SEQUENCE_LENGTH = 30
window = deque(maxlen=SEQUENCE_LENGTH)

# 2. Strict Debounce Variables (Since we have no "neutral" class)
CONFIDENCE_THRESHOLD = 0.75  # Must be 75% sure!
FRAMES_REQUIRED = 12         # Must predict the same thing 12 frames in a row
consecutive_count = 0
last_prediction = ""
display_text = "Waiting for sign..."

# 3. Exact Same MediaPipe Extraction + Nose Anchoring
def extract_and_normalize(results):
    # Pose: 33 points
    pose = np.array([[res.x, res.y, res.z] for res in results.pose_landmarks.landmark]).flatten() if results.pose_landmarks else np.zeros(33*3)
    nose_x, nose_y, nose_z = pose[0], pose[1], pose[2] if results.pose_landmarks else (0,0,0)

    # Hands: 21 points
    lh = np.array([[res.x, res.y, res.z] for res in results.left_hand_landmarks.landmark]).flatten() if results.left_hand_landmarks else np.zeros(21*3)
    rh = np.array([[res.x, res.y, res.z] for res in results.right_hand_landmarks.landmark]).flatten() if results.right_hand_landmarks else np.zeros(21*3)

    raw_features = np.concatenate([pose, lh, rh]) # 225 features

    # Normalize to Nose
    normalized = []
    if nose_x != 0 and nose_y != 0:
        for i in range(0, len(raw_features), 3):
            # Leave missing limbs as zeros
            if raw_features[i] == 0 and raw_features[i+1] == 0 and raw_features[i+2] == 0:
                normalized.extend([0.0, 0.0, 0.0])
            else:
                normalized.extend([
                    raw_features[i] - nose_x,
                    raw_features[i+1] - nose_y,
                    raw_features[i+2] - nose_z
                ])
        return np.array(normalized)
    return raw_features

# 4. Run Webcam
cap = cv2.VideoCapture(0)
with mp.solutions.holistic.Holistic(min_detection_confidence=0.5, min_tracking_confidence=0.5) as holistic:
    while cap.isOpened():
        ret, frame = cap.read()
        image = cv2.cvtColor(frame, cv2.COLOR_BGR2RGB)
        results = holistic.process(image)
        image = cv2.cvtColor(image, cv2.COLOR_RGB2BGR)

        # Process frame and add to sliding window
        features = extract_and_normalize(results)
        window.append(features)

        # Predict only when window is full (30 frames)
        if len(window) == SEQUENCE_LENGTH:
            res = model.predict(np.expand_dims(window, axis=0), verbose=0)[0]
            predicted_idx = np.argmax(res)
            confidence = res[predicted_idx]
            current_pred = classes[predicted_idx]

            # The "No-Neutral-Class" Filter Logic
            if confidence > CONFIDENCE_THRESHOLD:
                if current_pred == last_prediction:
                    consecutive_count += 1
                else:
                    consecutive_count = 1
                    last_prediction = current_pred
            else:
                consecutive_count = 0 

            # Only show if it hits the strict frame requirement
            if consecutive_count >= FRAMES_REQUIRED:
                display_text = f"{current_pred.replace('_', ' ').upper()} ({confidence:.2f})"
            elif consecutive_count == 0:
                display_text = "..." # Clears screen when hands drop/move randomly

        # Draw UI
        cv2.rectangle(image, (0,0), (640, 60), (0,0,0), -1)
        cv2.putText(image, display_text, (20, 40), cv2.FONT_HERSHEY_SIMPLEX, 1, (0, 255, 0), 2)
        cv2.imshow('Final Sign Language Translator', image)

        if cv2.waitKey(10) & 0xFF == ord('q'): break

cap.release()
cv2.destroyAllWindows()
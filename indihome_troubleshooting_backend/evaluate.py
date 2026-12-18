import os
import joblib
import pandas as pd
from sklearn.model_selection import train_test_split
from sklearn.metrics import confusion_matrix, classification_report

BASE_DIR = os.path.dirname(os.path.abspath(__file__))
DATA_PATH = os.path.join(BASE_DIR, "data", "dataset_keluhan_indihome.csv")
model = joblib.load(os.path.join(BASE_DIR, "models", "nlp_classifier.pkl"))
vectorizer = joblib.load(os.path.join(BASE_DIR, "models", "tfidf_vectorizer.pkl"))

df = pd.read_csv(DATA_PATH)
X = df["text"]
y = df["category"]

X_train, X_test, y_train, y_test = train_test_split(
    X, y, test_size=0.2, random_state=42, stratify=y
)

X_test_vec = vectorizer.transform(X_test)
y_pred = model.predict(X_test_vec)

classes = list(model.classes_)
cm = confusion_matrix(y_test, y_pred, labels=classes)

print("=" * 65)
print("     MATRIKS EVALUASI MODEL MACHINE LEARNING (UNTUK SKRIPSI)     ")
print("=" * 65)
print("\n[CONFUSION MATRIX]")
cm_df = pd.DataFrame(cm, index=[f"Actual_{c}" for c in classes], columns=[f"Pred_{c}" for c in classes])
print(cm_df)

print("\n[TABEL EVALUASI LENGKAP: PRECISION, RECALL, F1-SCORE]")
print(classification_report(y_test, y_pred, digits=4))

# Simpan ke CSV untuk dimasukkan ke laporan Word/Excel
cm_csv_path = os.path.join(BASE_DIR, "confusion_matrix.csv")
cm_df.to_csv(cm_csv_path)
print(f"Confusion Matrix tersimpan ke: {cm_csv_path}")

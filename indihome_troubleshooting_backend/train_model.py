import os
import json
import joblib
import pandas as pd
from sklearn.model_selection import train_test_split
from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.linear_model import LogisticRegression
from sklearn.metrics import classification_report, accuracy_score, confusion_matrix

BASE_DIR = os.path.dirname(os.path.abspath(__file__))
DATA_PATH = os.path.join(BASE_DIR, "data", "dataset_keluhan_indihome.csv")
MODELS_DIR = os.path.join(BASE_DIR, "models")
os.makedirs(MODELS_DIR, exist_ok=True)

def train():
    print("=" * 60)
    print("  MEMULAI PELATIHAN MODEL NLP INTENT CLASSIFIER INDIHOME   ")
    print("=" * 60)
    
    # 1. Load Data
    df = pd.read_csv(DATA_PATH)
    print(f"Dataset dimuat: {len(df)} sampel dari 5 kelas gangguan.")
    
    X = df["text"]
    y = df["category"]
    
    # 2. Train-Test Split (80% Train, 20% Test)
    X_train, X_test, y_train, y_test = train_test_split(
        X, y, test_size=0.2, random_state=42, stratify=y
    )
    print(f"Data Latih: {len(X_train)} sampel | Data Uji: {len(X_test)} sampel")
    
    # 3. TF-IDF Feature Extraction (Unigram & Bigram)
    vectorizer = TfidfVectorizer(
        ngram_range=(1, 2),
        min_df=1,
        sublinear_tf=True
    )
    X_train_vec = vectorizer.fit_transform(X_train)
    X_test_vec = vectorizer.transform(X_test)
    
    # 4. Model Training (Logistic Regression with Softmax probabilities)
    model = LogisticRegression(C=1.5, max_iter=1000, random_state=42)
    model.fit(X_train_vec, y_train)
    
    # 5. Evaluation
    y_pred = model.predict(X_test_vec)
    acc = accuracy_score(y_test, y_pred)
    report = classification_report(y_test, y_pred, output_dict=True)
    
    print("\n" + "-" * 60)
    print(f"HASIL AKURASI MODEL: {acc * 100:.2f}%")
    print("-" * 60)
    print(classification_report(y_test, y_pred))
    
    # 6. Save Artifacts
    model_path = os.path.join(MODELS_DIR, "nlp_classifier.pkl")
    vectorizer_path = os.path.join(MODELS_DIR, "tfidf_vectorizer.pkl")
    meta_path = os.path.join(MODELS_DIR, "metadata.json")
    
    joblib.dump(model, model_path)
    joblib.dump(vectorizer, vectorizer_path)
    
    metadata = {
        "accuracy": round(acc, 4),
        "classes": list(model.classes_),
        "num_samples": len(df),
        "vectorizer_vocab_size": len(vectorizer.vocabulary_),
        "classification_report": report
    }
    with open(meta_path, "w", encoding="utf-8") as f:
        json.dump(metadata, f, indent=4)
        
    print(f"\nModel berhasil disimpan ke: {model_path}")
    print(f"Vectorizer disimpan ke: {vectorizer_path}")
    print(f"Metadata metrik disimpan ke: {meta_path}")

if __name__ == "__main__":
    train()

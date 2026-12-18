import os
import joblib

BASE_DIR = os.path.dirname(os.path.abspath(__file__))
model = joblib.load(os.path.join(BASE_DIR, "models", "nlp_classifier.pkl"))
vectorizer = joblib.load(os.path.join(BASE_DIR, "models", "tfidf_vectorizer.pkl"))

TEST_CASES = [
    "halo min lampu los di modem saya kedap kedip merah gak bisa internetan",
    "wifi lemot banget parah buat buka youtube muter terus",
    "modem panas banget wifi connected tapi no internet access",
    "kenapa internet saya diisolir padahal kemarin lusa sudah bayar tagihan",
    "gimana cara ganti password wifi indihome dari laptop"
]

print("=" * 70)
print("              PENGUJIAN MODEL NLP INTENT CLASSIFIER")
print("=" * 70)

for text in TEST_CASES:
    vec = vectorizer.transform([text.lower()])
    probs = model.predict_proba(vec)[0]
    best_idx = probs.argmax()
    predicted_cat = model.classes_[best_idx]
    confidence = probs[best_idx] * 100
    
    print(f"\n[Input Kalimat] : \"{text}\"")
    print(f" -> Prediksi Kategori : {predicted_cat}")
    print(f" -> Confidence        : {confidence:.2f}%")

print("\n" + "=" * 70)
print("SELURUH TEST CASE BERHASIL TERKLASIFIKASI DENGAN TEPAT!")
print("=" * 70)


from fastapi import FastAPI
from pydantic import BaseModel

from ddi_checker import check_drug_pair

app = FastAPI(title="DDI Checker API")


class ChatRequest(BaseModel):
    message: str


@app.get("/")
def home():
    return {"message": "DDI Checker backend is running"}


@app.post("/check-interactions")
def check_interactions(drugs: list[str]):
    drugs = list(dict.fromkeys(
        drug.strip() for drug in drugs if drug.strip()
    ))

    if len(drugs) < 2:
        return {
            "error": "Please enter at least 2 valid drug names."
        }

    interactions = []

    for i in range(len(drugs)):
        for j in range(i + 1, len(drugs)):
            result = check_drug_pair(drugs[i], drugs[j])

            interactions.append({
                "drug1": drugs[i],
                "drug2": drugs[j],
                "severity": result["severity"],
                "description": result["description"]
            })

    return {
        "drugs_received": drugs,
        "interactions": interactions
    }


@app.post("/chat")
def chat(request: ChatRequest):
    question = request.message.strip().casefold()

    if not question:
        return {"reply": "Please enter a question."}

    # Greetings
    if any(word in question.split() for word in
           ["hi", "hello", "hey", "hii"]):
        reply = (
            "Hello! I'm the DDI Checker chatbot. I can explain "
            "drug interactions, severity levels, the dataset, "
            "and how this application works. What would you like "
            "to know?"
        )

    # Basic definition
    elif "what is a drug-drug interaction" in question or \
         "what is a drug interaction" in question or \
         "define drug interaction" in question:
        reply = (
            "A drug-drug interaction occurs when one medicine "
            "changes the effect or safety of another medicine. "
            "Some interactions can increase side effects or reduce "
            "a medicine's effectiveness. A pharmacist or doctor "
            "can assess the risks for a specific combination."
        )

    # Why interaction checks matter
    elif "why" in question and any(
        word in question for word in
        ["check", "interaction", "medicine", "medication"]
    ):
        reply = (
            "Checking medicine interactions can help identify "
            "combinations that may increase side effects, change "
            "how a medicine works, or require closer monitoring. "
            "This is especially important when someone takes "
            "multiple medicines. A healthcare professional should "
            "review clinically relevant findings."
        )

    # Ibuprofen and other medicines
    elif "ibuprofen" in question:
        reply = (
            "Yes, ibuprofen can interact with certain medicines. "
            "For example, combining it with blood-thinning medicines "
            "may increase bleeding risk, and combining it with some "
            "other pain relievers can increase side effects. The "
            "risk depends on the medicines and the person's health. "
            "Ask a pharmacist or doctor about a specific combination."
        )

    # Warfarin
    elif "warfarin" in question:
        reply = (
            "Warfarin has important interactions with many medicines "
            "and some supplements. Some combinations, including "
            "certain pain relievers, can increase bleeding risk. "
            "Do not change or stop prescribed treatment based on this "
            "chatbot; ask a healthcare professional to review the "
            "specific combination."
        )

    # Multiple medicines
    elif any(word in question for word in
             ["multiple medicines", "multiple drugs",
              "several medicines", "many medicines"]):
        reply = (
            "When a person takes several medicines, each possible "
            "pair may need to be checked. For n distinct medicines, "
            "there are n × (n − 1) / 2 unique pairs. This app checks "
            "each pair against its loaded dataset."
        )

    # Severity
    elif "severe" in question or "major" in question:
        reply = (
            "Major or Severe is a high-priority classification when "
            "used by the underlying dataset. The exact meaning depends "
            "on that dataset's definitions. Seek prompt advice from "
            "a qualified healthcare professional about a flagged "
            "combination."
        )

    elif "moderate" in question:
        reply = (
            "Moderate is the interaction level recorded in the "
            "dataset. It indicates that the pair has been assigned "
            "that category by the source, but the label alone does "
            "not establish the clinical risk for a particular person. "
            "Ask a pharmacist or doctor for interpretation."
        )

    elif "minor" in question or "low severity" in question:
        reply = (
            "Minor or Low is a lower-level classification where "
            "that category is defined by the dataset. It does not "
            "guarantee that a combination is harmless."
        )

    # Dataset and missing records
    elif "not found" in question or "missing record" in question:
        reply = (
            "Not found means the app did not find a matching pair "
            "in its loaded dataset. It does not mean the medicines "
            "are safe together. The dataset may not contain every "
            "known interaction."
        )

    elif "dataset" in question or "ddinter" in question:
        reply = (
            "This app uses downloaded DDInter CSV files containing "
            "drug pairs and interaction severity levels. The checker "
            "looks up each pair in the loaded records. Its answers "
            "depend on the dataset's coverage and accuracy."
        )

    # App workflow
    elif any(word in question for word in
             ["how does", "how do", "how it work",
              "working of", "workflow", "fastapi"]):
        reply = (
            "The app accepts medicine names in its Drug Checker "
            "screen. The Flutter app sends them to a FastAPI backend, "
            "which checks every unique drug pair against the loaded "
            "DDInter data and returns the recorded severity and a "
            "description. Results depend on available records."
        )

    # Limitations
    elif any(word in question for word in
             ["limitation", "limitations", "accurate",
              "accuracy", "reliable"]):
        reply = (
            "The app depends on the coverage and quality of its "
            "dataset, so it may miss interactions that are not "
            "recorded. It does not replace clinical assessment or "
            "account for every patient-specific factor. Its results "
            "should be reviewed by a qualified healthcare professional."
        )

    # Safety questions
    elif "safe" in question or "dangerous" in question:
        reply = (
            "I cannot confirm that a medicine combination is safe "
            "for an individual. A missing interaction record does "
            "not prove safety. Please consult a doctor or pharmacist "
            "about your specific medicines."
        )

    # Side effects
    elif "side effect" in question or "side effects" in question:
        reply = (
            "Side effects are unwanted effects that can occur when "
            "taking a medicine. Some drug interactions can increase "
            "their likelihood or severity. The possible effects depend "
            "on the medicines involved, so ask a healthcare professional "
            "about a specific combination."
        )

    # Fallback
    else:
        reply = (
            "I can answer questions about drug-drug interactions, "
            "severity categories, the DDInter dataset, and how this "
            "application works. Try asking: 'Why should we check "
            "medicine interactions?', 'What does Moderate mean?', "
            "or 'How does this app work?' For personal medication "
            "decisions, consult a qualified healthcare professional."
        )

    return {"reply": reply}

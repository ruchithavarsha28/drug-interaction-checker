
from ddi_checker import check_drug_pair


def test_aspirin_and_warfarin_is_major():
    result = check_drug_pair("aspirin", "warfarin")

    assert result is not None
    assert result["severity"] == "Major"


def test_reversing_drug_order_gives_same_result():
    forward = check_drug_pair("aspirin", "warfarin")
    reverse = check_drug_pair("warfarin", "aspirin")

    assert forward is not None
    assert reverse is not None
    assert forward["severity"] == reverse["severity"]


def test_drug_names_are_case_insensitive():
    lower = check_drug_pair("aspirin", "warfarin")
    mixed = check_drug_pair("ASPIRIN", "Warfarin")

    assert lower is not None
    assert mixed is not None
    assert lower["severity"] == mixed["severity"]


def test_unknown_drug_pair_is_reported_as_not_found():
    result = check_drug_pair(
        "unknown_test_drug_alpha",
        "unknown_test_drug_beta",
    )

    assert result is not None
    assert result["severity"] == "Not found in DDInter dataset"
    assert (
        "does not mean the combination is safe"
        in result["description"]
    )

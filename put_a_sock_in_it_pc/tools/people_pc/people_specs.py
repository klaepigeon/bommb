"""Who the PC build's people are (MakeHuman macros, skin, hair, clothes). Used by make_people.py and make_psx_people.py."""
PEOPLE = {
    # Kurt: the hands you see, and the body when there's a mirror. Forties, tired, a dark jacket, boots.
    "kurt": {"phenotype": {"gender": 1.0, "age": 0.62, "muscle": 0.55, "weight": 0.5, "height": 0.55, "proportions": 0.5,
                           "cupsize": 0.5, "firmness": 0.5, "race": {"african": 0.0, "asian": 0.0, "caucasian": 1.0}},
             "skin": "middleage_caucasian_male", "hair": "short02", "eyebrows": "eyebrow001",
             "clothes": ["male_casualsuit05", "shoes03"]},
    # Marta: an old woman at her table. Small, heavy, grey, a blouse and skirt.
    "marta": {"phenotype": {"gender": 0.0, "age": 0.92, "muscle": 0.3, "weight": 0.68, "height": 0.4, "proportions": 0.4,
                            "cupsize": 0.5, "firmness": 0.2, "race": {"african": 0.0, "asian": 0.0, "caucasian": 1.0}},
              "skin": "old_caucasian_female", "hair": "bob02", "eyebrows": "eyebrow010",
              "clothes": ["female_elegantsuit01", "shoes04"]},
    # The town's citizens (Chapter 1, behind the hole): bodies only. Who they are is for Ki or
    # Jules to write; ids are placeholders.
    "citizen_a": {"phenotype": {"gender": 1.0, "age": 0.85, "muscle": 0.4, "weight": 0.4, "height": 0.45, "proportions": 0.5,
                                "cupsize": 0.5, "firmness": 0.5, "race": {"african": 0.0, "asian": 0.0, "caucasian": 1.0}},
                  "skin": "old_caucasian_male", "hair": "short04", "eyebrows": "eyebrow001", "clothes": ["male_elegantsuit01", "shoes02"]},
    "citizen_b": {"phenotype": {"gender": 0.0, "age": 0.55, "muscle": 0.45, "weight": 0.55, "height": 0.5, "proportions": 0.5,
                                "cupsize": 0.5, "firmness": 0.5, "race": {"african": 0.0, "asian": 0.0, "caucasian": 1.0}},
                  "skin": "middleage_caucasian_female", "hair": "braid01", "eyebrows": "eyebrow010", "clothes": ["female_casualsuit02", "shoes04"]},
    "citizen_c": {"phenotype": {"gender": 1.0, "age": 0.4, "muscle": 0.7, "weight": 0.6, "height": 0.65, "proportions": 0.5,
                                "cupsize": 0.5, "firmness": 0.5, "race": {"african": 0.0, "asian": 0.0, "caucasian": 1.0}},
                  "skin": "young_caucasian_male", "hair": "short01", "eyebrows": "eyebrow001", "clothes": ["male_worksuit01", "shoes06"]},
    "citizen_d": {"phenotype": {"gender": 0.0, "age": 0.3, "muscle": 0.35, "weight": 0.4, "height": 0.45, "proportions": 0.5,
                                "cupsize": 0.5, "firmness": 0.5, "race": {"african": 0.0, "asian": 0.0, "caucasian": 1.0}},
                  "skin": "young_caucasian_female", "hair": "ponytail01", "eyebrows": "eyebrow010", "clothes": ["female_casualsuit01", "shoes01"]},
    "citizen_e": {"phenotype": {"gender": 1.0, "age": 0.7, "muscle": 0.45, "weight": 0.75, "height": 0.5, "proportions": 0.5,
                                "cupsize": 0.5, "firmness": 0.5, "race": {"african": 0.0, "asian": 0.0, "caucasian": 1.0}},
                  "skin": "middleage_caucasian_male", "hair": "short03", "eyebrows": "eyebrow001", "clothes": ["male_casualsuit02", "shoes05", "fedora01"]},
}

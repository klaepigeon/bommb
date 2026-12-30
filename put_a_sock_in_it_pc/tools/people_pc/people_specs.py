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
}


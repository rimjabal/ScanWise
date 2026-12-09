# -*- coding: utf-8 -*-
"""Remaining UML-style sequences (8) and activities (3), EMSI course style.

These complement diagrams_a.py and diagrams_b.py so that every sequence and
activity diagram of the dossier exists in the course format.
"""

from __future__ import annotations

from coo_svg import BLUE, GREY, INK, PALE, Canvas


def _sequence(title: str, names: list[str], width: int, height: int,
              bottom: int | None = None, box_width: int = 160):
    c = Canvas(width, height, title)
    xs = [95 + i * (width - 190) / (max(1, len(names) - 1))
          for i in range(len(names))]
    end = bottom or (height - 90)
    for x, name in zip(xs, names):
        c.lifeline(x, 90, end, name, box_width)
    return c, xs


def _m(c, xs, i, j, y, label, reply=False, dashed=False, size=9.5,
       anchor=None):
    c.message(xs[i], xs[j], y, label, reply=reply, dashed=dashed,
              size=size, anchor_x=anchor)


def _self(c, x, y, label, size=9.5, label_x=None):
    c.line(x, y, x + 55, y, arrow="ar", sw=1.2)
    c.line(x + 55, y, x, y + 20, arrow="ar", sw=1.2)
    c.text((x + 70) if label_x is None else label_x, y + 4, label,
           size=size, anchor="start")


def _flow_link(c, x1, y1, x2, y2, label="", lx=None, ly=None, arrow=True):
    c.line(x1, y1, x2, y2, arrow="ar" if arrow else None, sw=1.2)
    if label:
        c.text((x1 + x2) / 2 if lx is None else lx,
               (y1 + y2) / 2 - 8 if ly is None else ly,
               label, size=9.5, color=GREY)


def seq_01():
    c, xs = _sequence(
        "5.2. Séquence système — authentification",
        ["Utilisateur", "LoginScreen /\nRegisterScreen", "AuthService",
         "Supabase Auth", "ProfileService"],
        1400, 1010, 940, 175)
    _m(c, xs, 0, 1, 155, "saisit email + mot de passe")
    _self(c, xs[1], 205, "validation du formulaire")
    _m(c, xs, 1, 2, 265, "login(email, password) ou register(...)")
    _m(c, xs, 2, 3, 315, "signInWithPassword / signUp")
    c.frame(180, 350, 1050, 500, "alt")
    c.text(200, 385, "identifiants valides", size=10, anchor="start")
    _m(c, xs, 3, 2, 415, "Session + user", reply=True)
    _m(c, xs, 2, 4, 455, "load()")
    _m(c, xs, 4, 2, 495, "UserProfile (diabète / hypertension / cholestérol)",
       reply=True, size=9)
    _m(c, xs, 2, 1, 540, "null (succès)", reply=True)
    _m(c, xs, 1, 0, 580, "navigation vers /home", reply=True)
    c.text(200, 625, "email à confirmer", size=10, anchor="start")
    _m(c, xs, 3, 2, 655, "session vide", reply=True)
    _m(c, xs, 2, 1, 690, "confirmEmailSent", reply=True)
    _m(c, xs, 1, 0, 725, "SnackBar « confirmez votre email »", reply=True, size=9)
    c.text(200, 765, "erreur", size=10, anchor="start")
    _m(c, xs, 3, 2, 795, "AuthException", reply=True)
    _m(c, xs, 2, 1, 825, "AuthError traduit", reply=True)
    _m(c, xs, 1, 0, 855, "SnackBar d'erreur", reply=True)
    c.note(180, 900, 1050, 76, [
        "Profil chargé : maladie active = diabète / hypertension / cholestérol.",
        "Langue appliquée (FR/EN/AR), puis synchronisation lancée avant /home.",
    ])
    return c


def seq_04():
    c, xs = _sequence(
        "5.2. Séquence système — photo des ingrédients",
        ["Utilisateur", "IngredientPhotoScreen", "image_picker",
         "OcrService (ML Kit)", "ScoreService", "RagService (RAG interne)",
         "Base de connaissances"],
        1480, 1120, 1050, 150)
    _m(c, xs, 0, 1, 150, "photographie la liste d'ingrédients")
    _m(c, xs, 1, 2, 200, "pickImage()")
    _m(c, xs, 2, 1, 245, "File", reply=True)
    _m(c, xs, 1, 3, 290, "recognizeText(File)")
    _m(c, xs, 3, 1, 335, "texte brut (latin)", reply=True)
    _m(c, xs, 1, 0, 380, "champ de texte éditable", reply=True)
    _m(c, xs, 0, 1, 425, "corrige puis valide")
    _m(c, xs, 1, 4, 470, "estimateFromText(text)")
    _m(c, xs, 4, 1, 515, "ScoreResult estimé (E-nombres)", reply=True)
    _m(c, xs, 1, 5, 560, "analyzeIngredients(text, maladie)")
    _m(c, xs, 5, 6, 605, "retrieve(extraits pertinents)")
    _m(c, xs, 6, 5, 650, "règles + sources", reply=True)
    c.frame(180, 685, 1120, 210, "alt")
    c.text(200, 720, "RAG disponible", size=10, anchor="start")
    _m(c, xs, 5, 1, 755, "explication sourcée", reply=True)
    c.text(200, 805, "RAG indisponible", size=10, anchor="start")
    _m(c, xs, 5, 1, 840, "null", reply=True)
    c.text(200, 875, "estimation locale conservée, sans source externe",
           size=9.5, anchor="start", color=BLUE)
    _self(c, xs[1], 920, "addPhotoScan(name, general, scoreMaladie)")
    _m(c, xs, 1, 0, 985, "score « Estimated » + références si disponibles",
       reply=True, size=9)
    return c


def seq_05():
    c, xs = _sequence(
        "5.2. Séquence système — recherche d'un aliment",
        ["Utilisateur", "FoodSearchScreen", "FoodSearchService",
         "Open Food Facts /\nproduits locaux", "RagService",
         "NutritionCalcService", "GymService"],
        1480, 1170, 1100, 150)
    _m(c, xs, 0, 1, 150, "« 2 eggs » / « 150 g riz » / dictée vocale", size=9)
    _m(c, xs, 1, 2, 200, "parseQuery(texte)")
    _m(c, xs, 2, 1, 245, "FoodQuery(nom, quantité, unité)", reply=True)
    _m(c, xs, 1, 2, 290, "search(query)")
    _self(c, xs[2], 335, "searchLocal(foods.json, aliments marocains)")
    c.frame(180, 375, 1120, 370, "alt")
    c.text(200, 410, "résultat local", size=10, anchor="start")
    _m(c, xs, 2, 1, 445, "FoodItem (source = local)", reply=True)
    c.text(200, 490, "sinon : Open Food Facts", size=10, anchor="start")
    _m(c, xs, 2, 3, 525, "cgi/search.pl")
    _m(c, xs, 3, 2, 565, "produits", reply=True)
    c.text(200, 605, "produit trouvé", size=9.5, anchor="start")
    _m(c, xs, 2, 1, 640, "FoodItem (source = openfoodfacts)", reply=True, size=9)
    c.text(200, 680, "sinon : estimation RAG", size=9.5, anchor="start")
    _m(c, xs, 2, 4, 715, "estimateFood(query, maladie)")
    _m(c, xs, 4, 2, 750, "FoodItem (source = rag, « Estimated »)",
       reply=True, size=9)
    _m(c, xs, 1, 5, 805, "scale(food, grams) + applyDiseaseRules", size=9)
    _m(c, xs, 5, 1, 850, "kcal, macros, avertissements maladie", reply=True)
    _m(c, xs, 0, 1, 900, "« Add to today »")
    _m(c, xs, 1, 6, 950, "addFood(food, name, grams)")
    c.note(180, 1000, 1120, 70, [
        "Ordre de recherche : aliments marocains (foods.json) → Open Food Facts → estimation RAG.",
    ])
    return c


def seq_06():
    c, xs = _sequence(
        "5.2. Séquence système — calcul Gym",
        ["Utilisateur", "GymProfileScreen", "GymScreen",
         "NutritionCalcService", "PersonalScoreService", "GymService",
         "Supabase"],
        1480, 1130, 1060, 150)
    _m(c, xs, 0, 1, 150, "âge, sexe, taille, poids, objectif, activité", size=9)
    _m(c, xs, 1, 6, 200, "upsert colonnes Gym du profil")
    _m(c, xs, 1, 2, 245, "profil mis à jour", reply=True)
    _m(c, xs, 2, 3, 290, "compute(profile)")
    self_labels = [
        "BMR = 10·kg + 6.25·cm − 5·age ± constant",
        "TDEE = BMR × facteur(1..5)",
        "kcal = TDEE ± 400 / −500 (plancher 1500/1200)",
        "protéines 1.6/2.0/1.8 g/kg · lipides 25 % · glucides reste",
        "IMC + timeline (0.5 ou 0.25 kg/semaine)",
    ]
    for i, label in enumerate(self_labels):
        _self(c, xs[3], 335 + i * 45, label, size=9,
              label_x=xs[3] + 70)
    _m(c, xs, 3, 2, 590, "GymTargets (kcal, macros, BMI, semaines)",
       reply=True, size=9)
    _m(c, xs, 2, 4, 640, "contrainte maladie sur les macros")
    _m(c, xs, 4, 2, 685, "limites sucre / sodium / gras selon profil",
       reply=True, size=9)
    _m(c, xs, 2, 5, 730, "todayFoods() + weights()")
    _m(c, xs, 5, 2, 775, "totaux du jour + historique de poids", reply=True)
    _m(c, xs, 2, 0, 820, "objectifs compatibles maladie, anneau macro, graphique",
       reply=True, size=9)
    c.note(180, 900, 1120, 90, [
        "Diabète → limites sucres/glucides ; hypertension → sodium ; cholestérol → gras saturés.",
        "Le calcul reste local : seul le profil Gym est stocké dans Supabase.",
    ])
    return c


def seq_07():
    c, xs = _sequence(
        "5.2. Séquence système — plan de repas adapté",
        ["Utilisateur", "MealPlanScreen", "RagService (RAG interne)",
         "Base de connaissances", "PersonalScoreService", "GymService"],
        1400, 1200, 1130, 170)
    _m(c, xs, 0, 1, 150, "demande un plan d'une journée adapté à sa maladie",
       size=9)
    _m(c, xs, 1, 2, 200, "generateMealPlan(targets, maladie)")
    _m(c, xs, 2, 3, 250, "retrieve(recettes compatibles + sources)", size=9)
    _m(c, xs, 3, 2, 300, "extraits validés", reply=True)
    _m(c, xs, 2, 1, 350, "JSON {petit-déj, déjeuner, collation, dîner}",
       reply=True, size=9)
    c.frame(180, 390, 1050, 340, "loop : maximum 3 tentatives")
    _m(c, xs, 1, 4, 435, "checkDiseaseRules(chaque aliment)")
    c.text(200, 480, "critère incompatible", size=10, anchor="start")
    _m(c, xs, 4, 1, 520, "maladie + aliment + source", reply=True)
    _m(c, xs, 1, 2, 560, "regenerate(raison)")
    _m(c, xs, 2, 1, 600, "nouveau JSON", reply=True)
    c.text(200, 650, "plan conforme", size=10, anchor="start")
    _m(c, xs, 4, 1, 690, "aucun critère dépassé", reply=True)
    c.frame(180, 750, 1050, 210, "alt : résultat")
    c.text(200, 785, "critère persistant", size=10, anchor="start")
    _m(c, xs, 1, 0, 825, "bannière + plan signalé avec source", reply=True, size=9)
    c.text(200, 875, "plan validé", size=10, anchor="start")
    _m(c, xs, 1, 0, 915, "4 repas conformes aux macros et à la maladie",
       reply=True, size=9)
    _m(c, xs, 0, 1, 1010, "Save")
    _m(c, xs, 1, 5, 1060, "saveMealPlan(title, kcal, plan)")
    return c


def seq_08():
    c, xs = _sequence(
        "5.2. Séquence système — synchronisation hors ligne",
        ["StorageService", "CloudSyncService", "SQLite (scanwise.db)",
         "Supabase"],
        1200, 1080, 1010, 195)
    msgs = [
        (0, 1, 150, "sync(db, uid)", False),
        (1, 1, 200, "garde _running (une seule sync à la fois)", "self"),
        (1, 2, 255, "SELECT scans WHERE synced=0 AND deleted=0", False),
        (2, 1, 300, "scans locaux", True),
        (1, 3, 345, "insert scans", False),
        (3, 1, 390, "remote_id", True),
        (1, 2, 435, "UPDATE synced=1, remote_id=...", False),
        (1, 2, 480, "SELECT scans WHERE deleted=1", False),
        (1, 3, 525, "delete by remote_id", False),
        (1, 2, 570, "SELECT favorites WHERE synced=0", False),
        (1, 3, 615, "upsert favorites (user_id, barcode)", False),
        (1, 2, 660, "apply deleted favorites", False),
        (1, 3, 705, "SELECT scans + favorites distants (limit 200)", False),
        (3, 1, 750, "lignes distantes", True),
        (1, 2, 795, "INSERT OR IGNORE (nouvelles lignes)", False),
    ]
    for i, j, y, label, kind in msgs:
        if kind == "self":
            _self(c, xs[i], y, label, size=9, label_x=xs[i] + 60)
        else:
            _m(c, xs, i, j, y, label, reply=bool(kind), size=9)
    c.note(180, 880, 840, 90, [
        "Une seule synchronisation à la fois (garde _running).",
        "Toute erreur arrête la sync silencieusement ; retry lors du prochain appel.",
    ])
    return c


def seq_09():
    c, xs = _sequence(
        "5.2. Séquence système — chat avec le moteur RAG",
        ["Utilisateur", "ChatScreen", "speech_to_text",
         "RagService (RAG interne)", "Base de connaissances",
         "ChatHistoryService", "Supabase chat_messages"],
        1480, 1130, 1060, 150)
    _m(c, xs, 0, 1, 150, "tape une question ou appuie sur le micro", size=9)
    c.frame(180, 185, 1120, 130, "opt : dictée vocale")
    _m(c, xs, 1, 2, 225, "listen(locale fr_FR / en_US / ar_MA)", size=9)
    _m(c, xs, 2, 1, 270, "texte reconnu", reply=True)
    _m(c, xs, 1, 5, 340, "load(barcode)")
    _m(c, xs, 5, 6, 385, "SELECT messages")
    _m(c, xs, 6, 5, 430, "historique", reply=True)
    _m(c, xs, 1, 3, 475, "chat(question, produit, maladie, historique)", size=9)
    _m(c, xs, 3, 4, 520, "retrieve(OMS, ADA, DASH, ESC/EAS)", size=9)
    _m(c, xs, 4, 3, 565, "extraits + références", reply=True)
    _m(c, xs, 3, 1, 610, "réponse + sources (ou null si indisponible)",
       reply=True, size=9)
    _m(c, xs, 1, 5, 655, "save(barcode, message)")
    _m(c, xs, 5, 6, 700, "INSERT message")
    _m(c, xs, 1, 0, 745, "bulle de réponse + sources + disclaimer",
       reply=True, size=9)
    c.note(180, 830, 1120, 90, [
        "Le modèle répond uniquement à partir de la base validée.",
        "Sources affichées dans la bulle ; disclaimer médical conservé.",
    ])
    return c


def seq_10():
    c, xs = _sequence(
        "5.2. Séquence système — carte des magasins",
        ["Utilisateur", "StoresMapScreen", "LocationService",
         "Overpass API", "Nominatim + Photon", "flutter_map"],
        1400, 1130, 1060, 170)
    _m(c, xs, 0, 1, 150, "ouvre /stores-map")
    _m(c, xs, 1, 2, 200, "getPosition()")
    _m(c, xs, 2, 1, 245, "Position ou défaut Casablanca", reply=True)
    _m(c, xs, 1, 2, 290, "nearbyStores(me)")
    c.frame(180, 330, 1050, 200, "par : sources")
    _m(c, xs, 2, 3, 375, "requête supermarchés (12 s)")
    _m(c, xs, 3, 2, 415, "liste de magasins", reply=True)
    _m(c, xs, 2, 4, 460, "« supermarket » + query par chaîne", size=9)
    _m(c, xs, 4, 2, 500, "liste de magasins", reply=True)
    _self(c, xs[2], 565, "fusion, dédup (< 50 m), < 7 km, produits locaux d'abord",
          size=9, label_x=xs[2] + 70)
    c.frame(180, 620, 1050, 300, "alt : résultat")
    c.text(200, 655, "au moins une source OK", size=10, anchor="start")
    _m(c, xs, 2, 1, 695, "List~Store~ triée", reply=True)
    _m(c, xs, 1, 5, 735, "markers + tuiles OSM")
    _m(c, xs, 1, 0, 775, "carte + liste", reply=True)
    c.text(200, 825, "toutes les sources échouent", size=10, anchor="start")
    _m(c, xs, 2, 1, 865, "exception", reply=True)
    _m(c, xs, 1, 0, 905, "état d'erreur + bouton Retry", reply=True)
    return c


def actv_02():
    c = Canvas(1140, 1260, "5.3. Diagramme d'activité — authentification")
    c.start_marker(520, 65)
    _flow_link(c, 520, 85, 520, 115)
    c.diamond(520, 170, 230, 100, "Session Supabase existante ?")
    _flow_link(c, 640, 170, 815, 170, "oui", 720, 158)
    c.rounded(815, 143, 215, 56, "Charger profil + maladie + sync", fill=PALE)
    _flow_link(c, 922, 199, 922, 300)
    c.rounded(860, 303, 125, 50, "Home", fill=PALE)
    c.end_marker(922, 385)
    _flow_link(c, 520, 220, 260, 263, "non", 380, 225)
    c.rounded(150, 263, 220, 54, "Écran Login")
    _flow_link(c, 260, 317, 260, 365)
    c.diamond(260, 410, 190, 90, "Nouveau compte ?")
    _flow_link(c, 165, 410, 100, 410, "oui", 130, 398)
    c.rounded(30, 385, 75, 50, "Register")
    _flow_link(c, 67, 435, 67, 478)
    c.rounded(20, 478, 95, 54, "SignUp Supabase")
    _flow_link(c, 67, 532, 140, 579)
    c.diamond(140, 625, 210, 92, "Confirm email activé ?")
    _flow_link(c, 140, 671, 140, 723, "non", 155, 699)
    c.rounded(40, 723, 200, 54, "Profile Setup : diabète / hypertension / cholestérol",
              fill=PALE, size=9.5)
    _flow_link(c, 140, 777, 140, 825)
    c.rounded(60, 828, 160, 50, "Save profile")
    _flow_link(c, 220, 853, 1020, 853, arrow=False)
    _flow_link(c, 1020, 853, 1020, 315, arrow=False)
    _flow_link(c, 1020, 315, 985, 315)
    _flow_link(c, 35, 625, 35, 300, "oui", 20, 470, arrow=False)
    _flow_link(c, 35, 300, 150, 290)
    _flow_link(c, 355, 410, 450, 410, "non", 400, 398)
    c.rounded(450, 385, 190, 50, "Saisie email + mot de passe")
    _flow_link(c, 545, 435, 545, 475)
    c.diamond(545, 525, 180, 90, "Valides ?")
    _flow_link(c, 635, 525, 750, 525, "non", 690, 513)
    c.rounded(750, 500, 200, 54, "SnackBar erreur traduite", fill=PALE)
    # Retour explicite vers la saisie après une erreur traduite.
    _flow_link(c, 850, 500, 850, 360, "", 850, 430, arrow=False)
    _flow_link(c, 850, 360, 545, 360, arrow=False)
    _flow_link(c, 545, 360, 545, 385)
    _flow_link(c, 545, 570, 545, 628, "oui", 560, 600)
    c.rounded(465, 628, 160, 50, "Login Supabase")
    # Connexion réussie -> Home, sans flèche se terminant dans le vide.
    _flow_link(c, 625, 653, 1010, 653, arrow=False)
    _flow_link(c, 1010, 653, 1010, 340, arrow=False)
    _flow_link(c, 1010, 340, 985, 340)
    return c


def actv_03():
    c = Canvas(1020, 1160, "5.3. Diagramme d'activité — synchronisation")
    c.start_marker(500, 60)
    _flow_link(c, 500, 80, 500, 110)
    c.diamond(500, 165, 230, 100, "Sync déjà en cours ?")
    _flow_link(c, 615, 165, 830, 165, "oui", 720, 152)
    c.rounded(800, 140, 120, 50, "Fin", fill=PALE)
    c.end_marker(860, 225)
    _flow_link(c, 500, 215, 500, 250, "non", 515, 240)
    steps = [
        "Poser le garde _running",
        "Push scans pending",
        "Stocker remote_id + synced=1",
        "Supprimer scans distants marqués deleted",
        "Upsert favoris",
        "Appliquer favoris supprimés",
        "Tirer scans + favoris distants",
    ]
    y = 253
    for label in steps:
        c.rounded(340, y, 320, 50, label, fill="white", size=10)
        _flow_link(c, 500, y + 50, 500, y + 82)
        y += 84
    c.diamond(500, y + 45, 200, 92, "En ligne ?")
    y2 = y + 91
    _flow_link(c, 600, y + 45, 790, y + 45, "oui", 700, y + 33)
    c.rounded(730, y + 20, 220, 54, "INSERT OR IGNORE en local", fill=PALE, size=10)
    _flow_link(c, 400, y + 45, 230, y + 45, "non", 320, y + 33)
    c.rounded(105, y + 20, 220, 54, "Garder pour la prochaine sync",
              fill=PALE, size=10)
    _flow_link(c, 840, y + 74, 500, y + 160)
    _flow_link(c, 215, y + 74, 500, y + 160)
    c.rounded(380, y + 163, 240, 50, "Lever le garde")
    _flow_link(c, 500, y + 213, 500, y + 250)
    c.end_marker(500, y + 270)
    return c


def actv_04():
    c = Canvas(1120, 1270, "5.3. Diagramme d'activité — plan de repas sûr")
    c.start_marker(500, 60)
    _flow_link(c, 500, 80, 500, 110)
    c.rounded(300, 113, 400, 54, "Générer un plan via le moteur RAG interne",
              fill=PALE, size=10)
    _flow_link(c, 500, 167, 500, 200)
    c.rounded(270, 203, 460, 54, "Vérifier chaque aliment avec checkDiseaseRules",
              size=10)
    _flow_link(c, 500, 257, 500, 295)
    c.diamond(500, 350, 250, 105, "Critère maladie incompatible ?")
    c.diamond(870, 440, 190, 90, "Tentatives < 3 ?")
    _flow_link(c, 625, 350, 775, 440, "oui", 700, 370)
    _flow_link(c, 965, 440, 930, 510, "oui", 985, 470)
    c.rounded(830, 510, 200, 54, "Régénérer avec raison + source",
              fill=PALE, size=9.5)
    # Boucle de régénération : retour explicite à la vérification des aliments.
    _flow_link(c, 930, 564, 930, 590, arrow=False)
    _flow_link(c, 930, 590, 1010, 590, arrow=False)
    _flow_link(c, 1010, 590, 1010, 230, arrow=False)
    _flow_link(c, 1010, 230, 730, 230)
    _flow_link(c, 870, 485, 870, 623, "non", 885, 555)
    c.rounded(780, 623, 180, 54, "Bannière + plan signalé", fill=PALE, size=10)
    _flow_link(c, 870, 677, 870, 730)
    c.end_marker(870, 750)
    _flow_link(c, 500, 402, 440, 490, "non", 515, 430)
    c.diamond(440, 540, 250, 100, "Valeurs dans ±5 % des targets ?")
    _flow_link(c, 565, 540, 830, 540, "non", 700, 528, arrow=False)
    _flow_link(c, 830, 540, 830, 623)
    _flow_link(c, 440, 590, 440, 653, "oui", 455, 625)
    c.rounded(250, 653, 380, 54, "Afficher petit-déj / déjeuner / collation / dîner",
              size=9.5)
    _flow_link(c, 440, 707, 440, 762)
    c.diamond(440, 805, 180, 85, "Enregistrer ?")
    _flow_link(c, 440, 848, 440, 898, "oui", 455, 875)
    c.rounded(350, 898, 180, 50, "saveMealPlan", fill=PALE)
    _flow_link(c, 440, 948, 440, 1000)
    c.end_marker(440, 1020)
    _flow_link(c, 530, 805, 720, 805, "non", 615, 793)
    c.end_marker(720, 805)
    return c


DIAGRAMS_C = {
    "SEQ_01_Auth": seq_01,
    "SEQ_04_PhotoOCR": seq_04,
    "SEQ_05_RechercheAliment": seq_05,
    "SEQ_06_CalculGym": seq_06,
    "SEQ_07_PlanRepas": seq_07,
    "SEQ_08_SyncHorsLigne": seq_08,
    "SEQ_09_ChatIA": seq_09,
    "SEQ_10_CarteMagasins": seq_10,
    "ACTV_02_Authentification": actv_02,
    "ACTV_03_Synchronisation": actv_03,
    "ACTV_04_PlanRepas": actv_04,
}

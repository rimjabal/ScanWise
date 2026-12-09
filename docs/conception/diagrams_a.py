# -*- coding: utf-8 -*-
"""UML-style figures 1-9 (besoins + analyse), drawn the EMSI course way."""

from __future__ import annotations

from coo_svg import BLUE, GREY, INK, PALE, Canvas


def act_00():
    c = Canvas(1280, 720, "1. Diagramme d'acteurs — ScanWise")
    c.boundary(350, 90, 530, 510, "Système ScanWise")
    c.text(615, 155, "12 cas d'utilisation", size=11, color=GREY)
    c.usecase(615, 245, "S'authentifier", 220, 60)
    c.usecase(615, 340, "Scanner un produit", 220, 60)
    c.usecase(615, 435, "Voir le score maladie", 220, 60)
    c.note(390, 500, 200, 72, ["3 maladies uniquement", "RAG interne hébergé"])
    c.actor(135, 215, "Utilisateur non connecté", 0.85)
    c.actor(135, 440, "Utilisateur", 1.05)
    c.text(135, 515, "<<primary>>", size=9.5, color=BLUE, italic=True)
    c.line(135, 385, 135, 270, arrow="gen", sw=1.3)
    c.text(155, 330, "généralise", size=10, anchor="start", color=GREY)
    c.line(190, 440, 350, 330, arrow="ar")
    c.line(190, 215, 350, 175, arrow="ar")
    actors = [
        (140, "Moteur RAG interne"),
        (235, "Base validée OMS/ADA/DASH/ESC"),
        (330, "Supabase Auth + Postgres"),
        (425, "Open Food Facts"),
        (520, "OpenStreetMap / Overpass"),
    ]
    for y, label in actors:
        c.actor(1115, y, label, 0.72)
        c.line(880, max(180, y), 1055, y, arrow="arblue", stroke=BLUE)
    c.text(1080, 585, "<<secondary>>", size=9.5, color=BLUE, italic=True)
    return c


def ctx_01():
    c = Canvas(1300, 720, "4.1. Contexte statique — exigences et acteurs")
    c.boundary(300, 85, 690, 560, "Exigences fonctionnelles R1–R30")
    groups = [
        (140, "R1–R5   Compte, maladie, langue FR/EN/AR"),
        (240, "R6–R11  Scan, score général, score maladie"),
        (340, "R12–R18 Produit, explications RAG, alternatives"),
        (440, "R19–R22 Food, Gym, plan de repas"),
        (540, "R23–R30 Carte, sync, hors ligne, paramètres"),
    ]
    for y, label in groups:
        c.rect(330, y, 630, 66, fill="white", sw=1.2)
        c.text(645, y + 39, label, size=11.5, bold=True)
    c.actor(120, 365, "Utilisateur", 1.0)
    c.line(185, 365, 270, 365, sw=1.4)
    c.line(270, 170, 270, 575, sw=1.4)
    for y, _ in groups:
        c.line(270, y + 33, 330, y + 33, arrow="ar")
    c.text(225, 145, "<<primary>>", size=9.5, color=BLUE, italic=True)
    right = [
        (190, "Moteur RAG interne"),
        (300, "Base validée OMS/ADA/DASH/ESC"),
        (410, "Supabase"),
        (520, "Open Food Facts"),
        (610, "OpenStreetMap"),
    ]
    for y, label in right:
        c.actor(1160, y, label, 0.68)
        c.line(990, y + 10, 1115, y, arrow="arblue", stroke=BLUE)
    c.text(1060, 668, "<<secondary>>", size=9.5, color=BLUE, italic=True)
    return c


def uc_shell(c, x, y, w, h, name, legend_x=None):
    """Frontière du système et légende, dessinées comme le support EMSI."""
    c.rect(x, y, w, h, fill="white", sw=1.5)
    c.text(x, y - 12, "Frontière du système", size=9,
           anchor="start", color=GREY)
    c.line(x, y - 8, x, y, sw=0.9, stroke=GREY)
    c.text(x + w, y - 12, f"Nom du système : {name}", size=10.5,
           anchor="end", bold=True)
    if legend_x is not None:
        c.text(legend_x, y + h - 18, "Cas d'utilisation", size=9,
               anchor="start", color=GREY)
        c.line(legend_x - 14, y + h - 22, legend_x - 3, y + h - 22,
               sw=0.9, stroke=GREY)


def uc_00():
    c = Canvas(1480, 940, "4.2. Cas d'utilisation — vue globale")
    uc_shell(c, 180, 80, 1150, 780, "Système ScanWise", 1185)
    c.actor(85, 430, "Utilisateur", 1.05)
    c.text(85, 510, "<<primary>>", size=9.5, color=INK, italic=True)
    cases = [
        (380, 215, "S'authentifier"),
        (650, 215, "Renseigner sa maladie"),
        (920, 215, "Scanner un produit"),
        (1190, 215, "Score général"),
        (1190, 455, "Score maladie"),
        (920, 455, "Chat RAG"),
        (650, 455, "Plan de repas"),
        (380, 455, "Gérer le Gym"),
        (380, 700, "Rechercher un aliment"),
        (650, 700, "Historique / favoris"),
        (920, 700, "Trouver un magasin"),
        (1190, 700, "Configurer"),
    ]
    # Associations pleines, sans flèche : une par cas d'utilisation.
    c.line(140, 430, 220, 430, sw=1.3)
    c.line(220, 215, 220, 745, sw=1.3)
    for x, y, _ in cases:
        lane = y + 45
        c.line(220, lane, x, lane, sw=1.1)
        c.line(x, lane, x, y + 32, sw=1.1)
    c.text(168, 416, "Association", size=9, anchor="start", color=GREY)
    for x, y, label in cases:
        c.usecase(x, y, label, 215, 64, 11)

    def rel(x1, y1, x2, y2, label, ly=None):
        c.line(x1, y1, x2, y2, dash="6,4", arrow="aro", stroke=GREY)
        lx = (x1 + x2) / 2
        c.text(lx, (ly if ly is not None else (y1 + y2) / 2) - 8,
               f"<<{label}>>", size=9, color=GREY, italic=True)

    rel(1028, 215, 1082, 215, "include")
    rel(1190, 247, 1190, 423, "include", 340)
    # <<extend>> : l'extension (Chat RAG) pointe vers le cas de base.
    rel(1028, 455, 1082, 455, "extend")
    rel(1190, 423, 758, 247, "include", 320)
    # Le plan de repas est une extension OPTIONNELLE de la gestion du Gym :
    # la flèche part donc du cas extension vers le cas de base.
    rel(542, 455, 488, 455, "extend")
    return c


def uc_02():
    c = Canvas(1480, 900, "4.2. Cas d'utilisation — scan et score maladie")
    uc_shell(c, 180, 80, 960, 740, "Sous-système Scan & Score", 1150)
    c.actor(85, 400, "Utilisateur", 1.0)
    cases = [
        (470, 180, "Scanner le code-barres"),
        (850, 180, "Saisir le code manuellement"),
        (470, 310, "Récupérer le produit"),
        (850, 310, "Photo des ingrédients"),
        (470, 440, "Score général 0–100"),
        (850, 440, "Sources médicales"),
        (470, 570, "Score maladie"),
        (850, 570, "Alternatives locales"),
        (470, 700, "Critères nutritionnels"),
        (850, 700, "Ajouter aux favoris"),
    ]
    # Associations pleines, sans flèche : une par cas d'utilisation.
    c.line(140, 400, 230, 400, sw=1.3)
    c.line(230, 180, 230, 740, sw=1.3)
    for x, y, _ in cases:
        lane = y + 40
        c.line(230, lane, x, lane, sw=1.1)
        c.line(x, lane, x, y + 31, sw=1.1)
    c.text(165, 386, "Association", size=9, anchor="start", color=GREY)
    for x, y, label in cases:
        c.usecase(x, y, label, 300, 62, 11)

    # Généralisation : trait plein + triangle creux vers le cas général.
    c.line(700, 180, 620, 180, arrow="gen", sw=1.3)
    # <<extend>> : l'extension pointe vers le cas de base.
    c.line(850, 310, 620, 195, dash="6,4", arrow="aro", stroke=GREY)
    c.text(760, 245, "<<extend>>", size=9, color=GREY, italic=True)
    for y in (180, 310, 440, 570):
        c.line(470, y + 31, 470, y + 99, dash="6,4", arrow="aro",
               stroke=GREY)
        c.text(482, y + 68, "<<include>>", size=9, color=GREY,
               italic=True, anchor="start")
    c.line(620, 570, 700, 470, dash="6,4", arrow="aro", stroke=GREY)
    c.text(690, 520, "<<extend>>", size=9, color=GREY, italic=True)
    c.line(620, 440, 700, 540, dash="6,4", arrow="aro", stroke=GREY)
    c.text(690, 470, "<<extend>>", size=9, color=GREY, italic=True)
    # Ajouter aux favoris étend Récupérer le produit.
    c.line(700, 700, 740, 700, dash="6,4", sw=1.1, stroke=GREY)
    c.line(740, 700, 740, 380, dash="6,4", sw=1.1, stroke=GREY)
    c.line(740, 380, 620, 330, dash="6,4", arrow="aro", sw=1.1,
           stroke=GREY)
    c.text(752, 520, "<<extend>>", size=9, color=GREY, italic=True,
           anchor="start")
    c.actor(1300, 320, "Open Food Facts", 0.7)
    c.text(1300, 378, "<<secondary>>", size=9, color=INK, italic=True)
    c.line(1140, 310, 1225, 320, arrow="ar")
    c.actor(1300, 610, "Moteur RAG interne", 0.7)
    c.text(1300, 668, "<<secondary>>", size=9, color=INK, italic=True)
    c.line(1000, 440, 1225, 600, arrow="ar")
    return c


def seq_02():
    c = Canvas(1480, 1160, "5.2. Séquence système — scan d'un produit")
    xs = [110, 310, 510, 710, 910, 1110, 1310]
    names = ["Utilisateur", "ScannerScreen", "mobile_scanner", "FoodApiService",
             "StorageService", "ScoreService", "PersonalScoreService"]
    bottom = 1060
    for x, name in zip(xs, names):
        c.lifeline(x, 90, bottom, name, 145)
    c.message(xs[0], xs[1], 160, "ouvre /scanner")
    c.message(xs[1], xs[2], 215, "démarrer la caméra")
    c.message(xs[2], xs[1], 265, "code EAN-13 + vibration", reply=True)
    c.message(xs[1], xs[3], 315, "fetchProduct(barcode)")
    c.frame(180, 350, 1070, 210, "alt")
    c.text(200, 383, "en ligne et produit trouvé", size=10, anchor="start")
    c.message(xs[3], xs[1], 405, "Product", reply=True)
    c.text(200, 443, "hors ligne", size=10, anchor="start")
    c.message(xs[1], xs[4], 465, "getCachedProduct(barcode)")
    c.message(xs[4], xs[1], 500, "Product (copie locale)", reply=True)
    c.text(200, 535, "introuvable", size=10, anchor="start")
    c.message(xs[1], xs[0], 550, "proposer la photo des ingrédients", reply=True)
    c.message(xs[1], xs[5], 610, "score(product, profile)")
    c.message(xs[5], xs[6], 660, "apply(base, product, profile)")
    c.message(xs[6], xs[5], 710, "ScoreResult maladie + sources", reply=True)
    c.message(xs[5], xs[1], 760, "ScoreResult", reply=True)
    c.message(xs[1], xs[4], 810, "addScan(product, score)")
    c.message(xs[4], xs[1], 860, "sync() lancé en arrière-plan", reply=True)
    c.message(xs[1], xs[0], 910, "affiche /product", reply=True)
    c.note(760, 960, 520, 76, [
        "SQLite scanwise.db : synced = 0, disease_score, product_json",
        "3 maladies : diabète / hypertension / cholestérol",
        "Sources : OMS, ADA, DASH, ESC/EAS",
    ])
    return c


def seq_03():
    c = Canvas(1420, 960, "5.2. Séquence système — score personnalisé")
    xs = [110, 340, 570, 800, 1030, 1260]
    names = ["ProductScreen", "ScoreService", "AdditiveService",
             "PersonalScoreService", "KnowledgeBase", "ProfileService"]
    bottom = 910
    for x, name in zip(xs, names):
        c.lifeline(x, 90, bottom, name, 150)
    c.message(xs[0], xs[5], 155, "current")
    c.message(xs[5], xs[0], 205, "UserProfile (maladie active)", reply=True)
    c.message(xs[0], xs[1], 255, "score(product, profile)")
    c.message(xs[1], xs[2], 305, "lookup(additivesTags)")
    c.message(xs[2], xs[1], 355, "List~Additive~", reply=True)
    c.line(xs[1], 405, xs[1] + 55, 405, arrow="ar")
    c.line(xs[1] + 55, 405, xs[1], 425, arrow="ar")
    c.text(xs[1] + 95, 405, "nutrition = 0.6 N + 0.3 A + 0.1 O", size=9.5, anchor="start")
    c.message(xs[1], xs[3], 465, "apply(base, product, profile)")
    c.message(xs[3], xs[4], 515, "rules(maladie)")
    c.message(xs[4], xs[3], 565, "seuils + références", reply=True)
    c.frame(170, 595, 1090, 215, "alt : maladie")
    c.text(190, 630, "diabète de type 2", size=10, anchor="start")
    c.text(700, 630, "sucres, glucides, IG, fibres — OMS/ADA", size=9.5, anchor="start")
    c.text(190, 685, "hypertension", size=10, anchor="start")
    c.text(700, 685, "sel, sodium, potassium — OMS/DASH", size=9.5, anchor="start")
    c.text(190, 740, "hypercholestérolémie", size=10, anchor="start")
    c.text(700, 740, "gras saturés, trans, fibres — ESC/EAS", size=9.5, anchor="start")
    c.text(190, 790, "résultat : diseaseScore + notes + sources", size=10,
           anchor="start", bold=True, color=BLUE)
    c.message(xs[3], xs[1], 850, "ScoreResult", reply=True)
    c.message(xs[1], xs[0], 890, "ScoreResult complet", reply=True)
    return c


def actv_01():
    c = Canvas(950, 1180, "5.3. Diagramme d'activité — scan et score")
    cx = 400
    c.start_marker(cx, 70)
    c.line(cx, 90, cx, 115, arrow="ar")
    c.rounded(cx - 130, 118, 260, 50, "Ouvrir le scanner")
    c.line(cx, 168, cx, 205, arrow="ar")
    c.diamond(cx, 250, 190, 90, "Code détecté ?")
    c.line(cx - 95, 250, 190, 250, arrow="ar")
    c.rounded(60, 222, 130, 56, "Erreur / saisie manuelle", fill=PALE)
    c.line(190, 250, 190, 150, arrow="ar")
    c.text(205, 195, "non", size=10, color=GREY)
    c.line(cx, 295, cx, 330, arrow="ar")
    c.text(cx + 12, 318, "oui", size=10, color=GREY)
    c.rounded(cx - 130, 333, 260, 50, "Charger le produit")
    c.line(cx, 383, cx, 420, arrow="ar")
    c.diamond(cx, 465, 190, 90, "Produit trouvé ?")
    c.line(cx + 95, 465, 800, 465, arrow="ar")
    c.rounded(700, 437, 190, 56, "Photo des ingrédients", fill=PALE)
    c.line(795, 493, 795, 560, arrow="ar")
    c.rounded(700, 562, 190, 56, "OCR + estimation RAG", fill=PALE)
    c.text(700, 640, "fin (score estimé)", size=10, anchor="start", color=GREY)
    c.line(cx, 510, cx, 545, arrow="ar")
    c.text(cx + 12, 533, "oui", size=10, color=GREY)
    c.rounded(cx - 160, 548, 320, 52, "Score général = 0.6 N + 0.3 A + 0.1 O")
    c.line(cx, 600, cx, 635, arrow="ar")
    c.rounded(cx - 130, 638, 260, 52, "Score maladie (3 règles)")
    c.line(cx, 690, cx, 725, arrow="ar")
    c.diamond(cx, 770, 200, 92, "Critère maladie dépassé ?")
    c.line(cx + 100, 770, 800, 770, arrow="ar")
    c.rounded(700, 744, 190, 56, "Bannière + source médicale", fill=PALE)
    c.line(cx, 816, cx, 855, arrow="ar")
    c.text(cx + 12, 845, "non", size=10, color=GREY)
    c.rounded(cx - 140, 858, 280, 50, "Afficher la fiche produit")
    c.line(cx, 908, cx, 945, arrow="ar")
    c.rounded(cx - 130, 948, 260, 50, "Sauvegarder dans SQLite")
    c.line(cx, 998, cx, 1040, arrow="ar")
    c.end_marker(cx, 1060)
    return c


def io_01():
    c = Canvas(1150, 680, "5.3. Diagramme global d'interaction")
    c.start_marker(560, 65)
    c.line(560, 85, 560, 110, arrow="ar")
    c.rounded(430, 113, 260, 56, "réf : Authentification", fill=PALE)
    c.line(560, 169, 560, 215, arrow="ar")
    c.diamond(560, 265, 190, 90, "Connecté ?")
    c.line(465, 265, 250, 265, arrow="ar")
    c.text(350, 256, "non", size=10, color=GREY)
    c.rounded(120, 320, 260, 56, "réf : S'inscrire / Se connecter", fill=PALE)
    c.line(250, 320, 250, 180, arrow="ar")
    c.line(250, 180, 465, 180, arrow="ar")
    c.line(560, 310, 560, 355, arrow="ar")
    c.text(572, 340, "oui", size=10, color=GREY)
    c.rounded(410, 358, 300, 56, "réf : Scan, score général et score maladie", fill=PALE)
    c.line(560, 414, 560, 465, arrow="ar")
    c.diamond(560, 515, 190, 90, "Continue ?")
    c.line(655, 515, 840, 515, arrow="ar")
    c.rounded(845, 487, 260, 56, "réf : Food / Gym / RAG / Map", fill=PALE)
    c.line(975, 487, 975, 300, arrow="ar")
    c.line(975, 300, 560, 300, arrow="ar")
    c.line(560, 560, 560, 620, arrow="ar")
    c.text(572, 600, "non", size=10, color=GREY)
    c.end_marker(560, 638)
    c.line(410, 386, 250, 386, dash="6,4", arrow="aro", stroke=BLUE)
    c.note(90, 470, 230, 72, ["réf : Sync hors ligne", "SQLite ↔ Supabase"])
    return c


def cls_01():
    c = Canvas(1500, 1080, "5.4. Diagramme de classes de domaine")
    specs = [
        (60, 110, "Product", ["+barcode : String", "+name : String",
                              "+nutriments : Nutriments", "+additivesTags : List"],
         ["+isOrganic() : bool", "+mainCategory() : String"]),
        (400, 110, "Nutriments", ["+sugars : double", "+carbohydrates : double",
                                  "+glycemicIndex : double", "+salt : double",
                                  "+sodium : double", "+potassium : double",
                                  "+fiber : double", "+saturatedFat : double",
                                  "+transFat : double"], []),
        (740, 110, "Additive", ["+tag : String", "+risk : Risk", "+names : Map"], []),
        (1080, 110, "DiseaseRule", ["+disease : String", "+criteria : List",
                                    "+sources : String"],
         ["+evaluate(product) : int"]),
        (60, 400, "UserProfile", ["+id : String", "+language : String",
                                  "+maladies : 0..3", "+maladieActive : Maladie",
                                  "+gym : GymProfile"],
         ["+hasDisease(m) : bool"]),
        (400, 400, "GymProfile", ["+age : int", "+sex : String", "+heightCm : double",
                                  "+weightKg : double", "+goal : String"], []),
        (740, 400, "ScoreResult", ["+general : int", "+diseaseScore : int",
                                   "+notes : List", "+rulesApplied : List",
                                   "+sources : List"],
         ["+conflicts() : List"]),
        (1080, 400, "ProfileNote", ["+type : NoteType", "+kind : NoteKind",
                                    "+delta : int", "+source : String"], []),
        (400, 700, "FoodItem", ["+name : String", "+grams : double",
                                "+kcal : double", "+source : String"], []),
        (740, 700, "MealPlan", ["+title : String", "+kcal : int", "+plan : Map"], []),
    ]
    for x, y, name, attrs, methods in specs:
        c.class_box(x, y, 260, 190, name, attrs, methods, size=11.5)

    def assoc(x1, y1, x2, y2, name, m1, m2, lx=None, ly=None):
        c.line(x1, y1, x2, y2, sw=1.2)
        c.text(lx if lx is not None else (x1 + x2) / 2,
               (ly if ly is not None else (y1 + y2) / 2) - 8,
               name, size=9.5)
        c.text(x1 + (x2 - x1) * 0.08, y1 + (y2 - y1) * 0.08 - 6,
               m1, size=9, color=GREY)
        c.text(x1 + (x2 - x1) * 0.92, y1 + (y2 - y1) * 0.92 - 6,
               m2, size=9, color=GREY)

    # Product — Nutriments
    assoc(320, 205, 400, 205, "contient", "1", "1")
    # Product — Additive (le lien passe sous Nutriments, il ne le traverse pas)
    c.line(320, 270, 350, 270, sw=1.2)
    c.line(350, 270, 350, 330, sw=1.2)
    c.line(350, 330, 870, 330, sw=1.2)
    c.line(870, 330, 870, 300, sw=1.2)
    c.text(610, 320, "référence", size=9.5)
    c.text(302, 288, "1", size=9, color=GREY)
    c.text(878, 315, "0..*", size=9, color=GREY)
    # Product — DiseaseRule (corridor du haut)
    c.line(190, 110, 190, 70, sw=1.2)
    c.line(190, 70, 1210, 70, sw=1.2)
    c.line(1210, 70, 1210, 110, sw=1.2)
    c.text(700, 61, "évalué par", size=9.5)
    c.text(205, 104, "1", size=9, color=GREY)
    c.text(1240, 104, "0..*", size=9, color=GREY)
    # UserProfile — GymProfile
    assoc(320, 495, 400, 495, "possède", "1", "1")
    # UserProfile — ScoreResult (corridor du bas)
    c.line(190, 590, 190, 650, sw=1.2)
    c.line(190, 650, 740, 650, sw=1.2)
    c.line(740, 650, 740, 590, sw=1.2)
    c.text(465, 641, "génère", size=9.5)
    c.text(178, 582, "1", size=9, color=GREY)
    c.text(748, 582, "0..*", size=9, color=GREY)
    # UserProfile — MealPlan
    c.line(250, 590, 250, 680, sw=1.2)
    c.line(250, 680, 740, 680, sw=1.2)
    c.line(740, 680, 740, 700, sw=1.2)
    c.text(480, 671, "planifie", size=9.5)
    c.text(238, 582, "1", size=9, color=GREY)
    c.text(748, 698, "0..*", size=9, color=GREY)
    # ScoreResult — ProfileNote
    assoc(1000, 495, 1080, 495, "explique", "1", "0..*")
    # DiseaseRule — ScoreResult (corridor entre les deux boîtes de droite)
    c.line(1150, 300, 1150, 350, sw=1.2)
    c.line(1150, 350, 1050, 350, sw=1.2)
    c.line(1050, 350, 1050, 620, sw=1.2)
    c.line(1050, 620, 1000, 620, sw=1.2)
    c.line(1000, 620, 1000, 590, sw=1.2)
    c.text(1060, 500, "applique", size=9.5, anchor="start")
    c.text(1158, 315, "0..*", size=9, color=GREY)
    c.text(980, 612, "1", size=9, color=GREY)
    # FoodItem — MealPlan
    assoc(660, 795, 740, 795, "contient", "0..*", "1..*")
    c.note(1080, 700, 290, 108, [
        "3 maladies uniquement :",
        "• diabète de type 2 — OMS/ADA",
        "• hypertension — OMS/DASH",
        "• cholestérol — ESC/EAS",
    ])
    return c


DIAGRAMS_A = {
    "ACT_00_Acteurs": act_00,
    "CTX_01_ContexteStatique": ctx_01,
    "UC_00_VueGlobale": uc_00,
    "UC_02_ScanScore": uc_02,
    "SEQ_02_ScanProduit": seq_02,
    "SEQ_03_ScorePersonnalise": seq_03,
    "ACTV_01_ScanScore": actv_01,
    "IO_01_GlobalInteraction": io_01,
    "CLS_01_ClassesDomaine": cls_01,
}

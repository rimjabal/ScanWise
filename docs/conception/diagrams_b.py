# -*- coding: utf-8 -*-
"""UML-style figures 10-18 (conception + supplémentaires), EMSI course style."""

from __future__ import annotations

from coo_svg import BLUE, GREY, INK, PALE, Canvas, wrap


def cmp_01():
    c = Canvas(1270, 760, "6.1. Diagramme de composants")
    groups = [
        (60, 95, 250, 500, "<<component>> Présentation", [
            "ScannerScreen", "ProductScreen", "GymScreen", "ChatScreen"]),
        (400, 95, 300, 500, "<<component>> Contrôle / Services", [
            "ScoreService", "PersonalScoreService", "RagService",
            "StorageService", "LocationService"]),
        (790, 95, 200, 500, "<<component>> Données", [
            "SQLite scanwise.db", "Supabase Postgres", "Base connaissances"]),
        (1080, 95, 160, 500, "<<component>> Externes", [
            "Open Food Facts", "Serveur RAG interne", "Overpass / OSM"]),
    ]
    for x, y, w, h, label, items in groups:
        c.boundary(x, y, w, h, label)
        for i, item in enumerate(items):
            c.component(x + 18, y + 55 + i * 88, w - 36, 62, item, 10)
    for y in (185, 355, 525):
        c.line(310, y, 400, y, arrow="ar", stroke=BLUE)
    for y in (185, 355, 525):
        c.line(700, y, 790, y, arrow="ar", stroke=BLUE)
    for y in (185, 355, 525):
        c.line(990, y, 1080, y, arrow="ar", stroke=BLUE)
    c.text(355, 690, "utilise", size=10, color=BLUE)
    c.text(745, 690, "accède", size=10, color=BLUE)
    c.text(1035, 690, "appelle", size=10, color=BLUE)
    return c


def dep_01():
    c = Canvas(1180, 880, "6.1. Diagramme de déploiement")
    phone = (60, 260, 280, 300)
    remotes = [
        (560, 100, 300, 160, "<<device>> Supabase Cloud", [
            "Postgres + Auth + Storage", "RLS par utilisateur"]),
        (560, 330, 300, 160, "<<device>> Serveur RAG interne (équipe)", [
            "Modèle open source", "Base validée OMS/ADA/DASH/ESC"]),
        (560, 560, 300, 160, "<<device>> APIs publiques", [
            "Open Food Facts", "OpenStreetMap / Overpass"]),
    ]
    c.node(*phone, "<<device>> Téléphone Android / iOS")
    for i, item in enumerate([
        "<<artifact>> app-release.apk / .ipa",
        "<<artifact>> scanwise.db (SQLite)",
        "Caméra / GPS / gyroscope / micro",
    ]):
        c.rect(80, 320 + i * 70, 252, 54, fill="white", sw=1.1)
        c.lines(206, 340 + i * 70, wrap(item, 30), size=9, leading=12)
    for x, y, w, h, label, items in remotes:
        c.node(x, y, w, h, label)
        for i, item in enumerate(items):
            c.rect(x + 16, y + 52 + i * 46, w - 32, 40, fill="white", sw=1.1)
            c.text(x + w / 2, y + 76 + i * 46, item, size=9)
    # Trois appels directs depuis le téléphone : aucun passage par Supabase.
    c.line(356, 330, 576, 164, arrow="ar", stroke=BLUE)
    c.text(466, 222, "HTTPS : Auth / Postgres", size=9, color=BLUE)
    c.line(356, 394, 576, 394, arrow="ar", stroke=BLUE)
    c.text(466, 380, "HTTPS : RAG sourcé", size=9, color=BLUE)
    c.line(356, 458, 576, 624, arrow="ar", stroke=BLUE)
    c.text(466, 566, "HTTP : Food Facts / OSM", size=9, color=BLUE)
    c.note(60, 775, 1000, 78, [
        "Le téléphone appelle directement Supabase, le serveur RAG et les APIs publiques.",
        "Le modèle open source est hébergé par l'équipe et génère depuis la base validée.",
    ])
    return c


def sta_01():
    c = Canvas(1300, 840, "6.2. Diagramme d'états-transitions — scan")
    states = [
        (120, 150, "Initial"), (360, 150, "Scanning"),
        (620, 150, "Loading"), (880, 150, "ProductFound"),
        (1140, 150, "Analyzing"),
        (120, 350, "Error"), (360, 350, "ManualEntry"),
        (620, 350, "NotFound"), (880, 350, "PhotoMode"),
        (880, 560, "DiseaseAlert"), (1140, 560, "Scored"),
        (880, 720, "Saved"),
    ]
    for x, y, label in states:
        c.state(x - 70, y - 27, 140, 54, label)

    def t(x1, y1, x2, y2, label, lx=None, ly=None, blue=False):
        c.line(x1, y1, x2, y2, arrow="ar", sw=1.2,
               stroke=BLUE if blue else INK)
        c.text((x1 + x2) / 2 if lx is None else lx,
               (y1 + y2) / 2 - 7 if ly is None else ly,
               label, size=9, color=BLUE if blue else GREY)

    c.start_marker(25, 150)
    c.line(40, 150, 50, 150, arrow="ar")
    t(190, 150, 290, 150, "ouvrir /scanner", 240, 137)
    t(430, 150, 550, 150, "code EAN détecté", 490, 137)
    t(360, 177, 360, 323, "saisie manuelle", 375, 255)
    # Erreur caméra puis nouvel essai : corridor à gauche, sans croisement.
    t(290, 350, 190, 350, "code invalide", 240, 337)
    c.line(50, 350, 30, 350, sw=1.2)
    c.line(30, 350, 30, 105, sw=1.2)
    c.line(30, 105, 360, 105, sw=1.2)
    c.line(360, 105, 360, 123, arrow="ar", sw=1.2)
    c.text(195, 95, "retry", size=9, color=GREY)
    # Code saisi manuellement : même corridor, un peu plus haut.
    c.line(430, 350, 490, 350, sw=1.2)
    c.line(490, 350, 490, 118, sw=1.2)
    c.line(490, 118, 620, 118, sw=1.2)
    c.line(620, 118, 620, 123, arrow="ar", sw=1.2)
    c.text(545, 108, "code valide", size=9, color=GREY)
    # Loading précède toujours ProductFound.
    t(690, 150, 810, 150, "produit trouvé", 750, 137)
    t(620, 177, 620, 323, "introuvable (null)", 635, 255)
    t(690, 350, 810, 350, "photographier", 750, 337)
    t(880, 323, 880, 177, "OCR + estimation RAG", 895, 255)
    t(950, 150, 1070, 150, "score(product)", 1010, 137)
    t(1140, 177, 1140, 533, "score calculé", 1155, 350)
    t(1100, 177, 940, 533, "critère dépassé", 1015, 330, blue=True)
    t(950, 560, 1070, 560, "source affichée", 1010, 545)
    t(1140, 587, 940, 693, "addScan()", 1070, 660)
    c.line(880, 747, 880, 778, arrow="ar", sw=1.2)
    c.end_marker(880, 795)
    return c


def obj_01():
    c = Canvas(1300, 600, "6.2. Diagramme d'objets — instantané")
    boxes = [
        (60, 100, 260, 200, "p : Product", [
            "barcode = '3017620422003'", "name = 'Chocolat noir 70%'",
            "nutriscoreGrade = 'd'", "sugars = 45 g / 100 g",
            "salt = 0.4 g / 100 g"]),
        (60, 360, 260, 180, "n : Nutriments", [
            "sugars = 45", "carbohydrates = 48", "saturatedFat = 22",
            "fiber = 10"]),
        (400, 100, 260, 180, "prof : UserProfile", [
            "language = 'fr'", "maladies = {diabète, hypertension}",
            "maladieActive = 'diabète'"]),
        (400, 340, 260, 180, "rule : DiseaseRule", [
            "disease = 'diabète'", "criteria = [sucres, glucides, IG, fibres]",
            "sources = [OMS, ADA]"]),
        (760, 100, 280, 200, "r : ScoreResult", [
            "general = 52", "diseaseScore = 31", "sources = [OMS, ADA]",
            "rulesApplied = [rule]"]),
        (760, 360, 250, 160, "note : ProfileNote", [
            "type = diabetesSugar", "kind = adjustment", "delta = -21"]),
        (1090, 100, 150, 170, "a : Additive", [
            "tag = 'en:e322'", "risk = limited"]),
    ]
    for x, y, w, h, name, values in boxes:
        c.object_box(x, y, w, h, name, values)

    def link(x1, y1, x2, y2, label, lx, ly):
        c.line(x1, y1, x2, y2, sw=1.2)
        c.text(lx, ly, label, size=9.5, color=BLUE)

    link(190, 300, 190, 360, "nutriments", 210, 337)
    # additivesTags passe par le corridor du haut, au-dessus de toutes les boîtes.
    c.line(190, 100, 190, 70, sw=1.2)
    c.line(190, 70, 1165, 70, sw=1.2)
    c.line(1165, 70, 1165, 100, sw=1.2)
    c.text(680, 61, "additivesTags", size=9.5, color=BLUE)
    link(530, 280, 530, 340, "évalue avec", 550, 317)
    link(660, 150, 760, 150, "évalué en", 710, 137)
    link(660, 380, 760, 280, "applique", 712, 317)
    link(900, 300, 900, 360, "notes", 920, 337)
    # Les tags de l'additif alimentent le score, sans traverser r.
    c.line(1165, 270, 1165, 330, sw=1.2)
    c.line(1165, 330, 1040, 330, sw=1.2)
    c.line(1040, 330, 1040, 280, sw=1.2)
    c.text(1100, 321, "tags", size=9.5, color=BLUE)
    return c


def pkg_01():
    c = Canvas(1080, 700, "6.2. Diagramme de packages / couches")
    packs = [
        (60, 100, 420, 210, "<<Layer>> Présentation",
         ["lib/screens", "lib/widgets", "lib/widgets/effects"]),
        (60, 360, 420, 250, "<<Layer>> Contrôle / Application",
         ["routes.dart", "services/score_service.dart",
          "services/personal_score_service.dart", "services/rag_service.dart"]),
        (560, 100, 440, 190, "<<Layer>> Métier / Domaine",
         ["lib/models", "lib/l10n"]),
        (560, 330, 440, 280, "<<Layer>> Infrastructure",
         ["services/storage_service.dart", "services/cloud_sync_service.dart",
          "services/food_api_service.dart", "supabase/schema.sql",
          "assets/knowledge/*"]),
    ]
    for x, y, w, h, label, items in packs:
        c.package(x, y, w, h, label)
        for i, item in enumerate(items):
            c.rect(x + 20, y + 58 + i * 34, w - 40, 26, fill="white", sw=1.0)
            c.text(x + 30, y + 76 + i * 34, item, size=9.5, anchor="start")
    c.line(480, 230, 560, 230, arrow="aro", stroke=BLUE, dash="6,4")
    c.line(480, 470, 560, 470, arrow="aro", stroke=BLUE, dash="6,4")
    c.line(270, 310, 270, 360, arrow="aro", stroke=BLUE, dash="6,4")
    c.text(780, 645, "dépendance", size=10, color=BLUE)
    return c


def com_02():
    c = Canvas(1280, 720, "6.4. Diagramme de communication — calcul du score")
    objects = [
        (70, 110, 190, 90, ":ProductScreen"),
        (360, 110, 200, 90, ":ScoreService"),
        (760, 110, 210, 90, ":AdditiveService"),
        (360, 430, 230, 100, ":PersonalScoreService"),
        (760, 430, 230, 100, ":Base connaissances"),
    ]
    for x, y, w, h, name in objects:
        c.rect(x, y, w, h, fill=PALE, sw=1.3)
        c.text(x + w / 2, y + h / 2 + 4, name, size=11, bold=True)
    def msg(x1, y1, x2, y2, label, lx=None, ly=None, dashed=False):
        c.line(x1, y1, x2, y2, arrow="aro" if dashed else "ar",
               dash="6,4" if dashed else None, sw=1.2)
        c.text((x1 + x2) / 2 if lx is None else lx,
               (y1 + y2) / 2 - 10 if ly is None else ly,
               label, size=9.5)
    msg(260, 145, 360, 145, "1. score(product, profile)")
    msg(560, 155, 760, 145, "1.1. lookup(additivesTags)", 660, 132)
    msg(760, 180, 560, 175, "1.1.1. List~Additive~", 660, 200, True)
    c.line(460, 200, 520, 200, arrow="ar")
    c.line(520, 200, 460, 220, arrow="ar")
    c.text(530, 210, "2. nutritionPoints(product)", size=9.5, anchor="start")
    c.line(460, 240, 520, 240, arrow="ar")
    c.line(520, 240, 460, 260, arrow="ar")
    c.text(530, 250, "3. additivePoints(additives)", size=9.5, anchor="start")
    msg(460, 270, 460, 430, "4. apply(base, product, profile)", 470, 350)
    msg(590, 455, 760, 455, "4.1. rules(maladie)", 675, 442)
    msg(760, 485, 590, 485, "4.1.1. seuils + sources", 675, 510, True)
    msg(460, 500, 460, 200, "4.2. notes + score maladie", 470, 400)
    msg(360, 180, 260, 180, "ScoreResult", 310, 230)
    c.note(70, 590, 900, 76, [
        " score = 0.6 × nutrition + 0.3 × additifs + 0.1 × bio",
        "Plafond 49 si additif à risque élevé, puis règles maladie (OMS/ADA/DASH/ESC).",
    ])
    return c


def pat_01():
    c = Canvas(1260, 700, "6.5. Design patterns")
    patterns = ["Singleton", "Facade", "Strategy", "Repository", "Observer"]
    services = [
        ["AuthService", "StorageService", "SettingsService"],
        ["FoodApiService", "RagService", "SupabaseService"],
        ["PersonalScoreService"], ["StorageService"], ["SettingsService"],
    ]
    for i, name in enumerate(patterns):
        x = 60 + i * 240
        c.class_box(x, 110, 200, 90, name, [], [], stereo="pattern", size=11.5)
        for j, svc in enumerate(services[i]):
            sy = 470 + j * 62
            c.rect(x + 10, sy, 180, 46, fill="white", sw=1.1)
            c.text(x + 100, sy + 29, svc, size=10.5, bold=True)
            c.line(x + 100, sy, x + 100, 240,
                   dash="6,4", arrow="aro", stroke=BLUE)
    c.text(630, 660, "<<realize>> — chaque service applique un pattern du cours",
           size=10.5, color=BLUE)
    return c


def flow_02():
    c = Canvas(1240, 1280,
               "Complément (hors UML strict) — Formule du score")
    cx = 470
    c.rounded(cx - 90, 60, 180, 50, "Produit alimentaire")
    c.line(cx, 110, cx, 285, arrow="ar")
    c.rounded(cx - 190, 288, 380, 54, "Nutri-Score A=100 B=80 C=55 D=30 E=10")
    c.line(cx, 342, cx, 380, arrow="ar")
    c.diamond(cx, 435, 200, 100, "Sans lettre ?")
    c.line(cx + 100, 435, 800, 435, arrow="ar")
    c.text(650, 425, "oui", size=10, color=GREY)
    c.rounded(700, 408, 470, 54, "100 − sucre − gras sat. − sel − kcal + fibres")
    c.line(935, 462, 935, 510, arrow="ar")
    c.rounded(700, 512, 470, 54, "Score nutrition", fill=PALE)
    c.line(cx, 485, cx, 540, arrow="ar")
    c.line(cx, 540, cx, 570, arrow="ar")
    c.rounded(cx - 180, 573, 360, 54, "Additifs : pire = 100 / 75 / 40 / 0")
    c.line(cx, 627, cx, 665, arrow="ar")
    c.diamond(cx, 720, 200, 100, "Risque élevé ?")
    c.line(cx + 100, 720, 800, 720, arrow="ar")
    c.text(650, 710, "oui", size=10, color=GREY)
    c.rounded(700, 694, 470, 54, "Plafond total à 49")
    c.line(935, 748, 935, 800, arrow="ar")
    c.rounded(700, 802, 470, 54, "Bio = 100 ou 0")
    c.line(cx, 770, cx, 820, arrow="ar")
    c.line(cx, 820, cx, 856, arrow="ar")
    c.rounded(cx - 190, 859, 380, 54, "score = 0.6 N + 0.3 A + 0.1 O",
              fill=PALE)
    c.line(cx, 913, cx, 945, arrow="ar")
    c.diamond(cx, 1000, 220, 105, "Maladie choisie ?")
    diseases = [
        (120, "Diabète de type 2", "Sucres, glucides, IG, fibres\nOMS + ADA"),
        (470, "Hypertension", "Sel, sodium, potassium\nOMS + DASH"),
        (820, "Cholestérol", "Gras saturés, gras trans, fibres\nESC/EAS"),
    ]
    for x, title, detail in diseases:
        c.line(cx, 1052, x + 140, 1090, arrow="ar")
        c.rounded(x, 1090, 280, 110, "", fill=PALE)
        c.text(x + 140, 1114, title, size=11, bold=True)
        c.lines(x + 140, 1138, detail.split("\n"), size=9.5, leading=14)
        c.line(x + 140, 1200, x + 140, 1232, arrow="ar")
    c.text(620, 1258, "Score adapté à la maladie", size=11, bold=True)
    return c


def time_01():
    c = Canvas(1180, 600,
               "Complément (hors UML strict) — Génération RAG sourcée")
    rows = [
        (110, "Question reçue", 0.15),
        (190, "Base validée", 0.55),
        (270, "Modèle open source", 0.82),
        (350, "Réponse + sources", 0.95),
    ]
    ticks = [(240, "t0"), (390, "t1"), (560, "t2"), (740, "t3"),
             (900, "t4"), (1060, "t5")]
    for x, label in ticks:
        c.line(x, 80, x, 430, dash="4,5", stroke=GREY, sw=1.0)
        c.text(x, 72, label, size=10, color=GREY, bold=True)
    for y, label, progress in rows:
        c.text(190, y + 5, label, size=11, bold=True, anchor="end")
        c.line(210, y, 1090, y, sw=1.1, stroke=GREY)
        c.line(210, y, 210 + progress * 880, y, sw=5, stroke=BLUE)
        c.circle(210 + progress * 880, y, 6, fill=INK, stroke=INK)
    c.note(210, 470, 880, 92, [
        "Récupération : OMS, ADA, DASH, ESC/EAS → extraits pertinents.",
        "Génération : le modèle hébergé rédige uniquement à partir des extraits.",
        "Si la base est indisponible : « sources indisponibles », aucun score modifié.",
    ])
    return c


DIAGRAMS_B = {
    "CMP_01_Composants": cmp_01,
    "DEP_01_Deploiement": dep_01,
    "STA_01_Scan": sta_01,
    "OBJ_01_Instantane": obj_01,
    "PKG_01_Packages": pkg_01,
    "COM_02_CalculerScore": com_02,
    "PAT_01_Patterns": pat_01,
    "FLOW_02_FormuleScore": flow_02,
    "TIME_01_RAG_Sources": time_01,
}

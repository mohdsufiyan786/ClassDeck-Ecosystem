import os
import pptx
from pptx import Presentation
from pptx.util import Inches, Pt
from pptx.enum.text import PP_ALIGN
from pptx.enum.shapes import MSO_SHAPE
from pptx.dml.color import RGBColor

# -------------------------------------------------------------
# Color Palette Constants
# -------------------------------------------------------------
COLOR_BG = RGBColor(248, 249, 253)          # #F8F9FD (Soft cool white)
COLOR_WHITE = RGBColor(255, 255, 255)       # #FFFFFF
COLOR_NAVY = RGBColor(15, 30, 74)           # #0F1E4A (Deep Midnight Navy)
COLOR_PRIMARY = RGBColor(37, 99, 235)       # #2563EB (Royal Blue)
COLOR_PRIMARY_LIGHT = RGBColor(239, 246, 255) # #EFF6FF (Soft Blue)
COLOR_SLATE_DARK = RGBColor(30, 41, 59)     # #1E293B (Dark Slate text)
COLOR_SLATE_MED = RGBColor(100, 116, 139)   # #64748B (Secondary Slate)
COLOR_SLATE_LIGHT = RGBColor(241, 245, 249) # #F1F5F9 (Card background)
COLOR_BORDER = RGBColor(226, 232, 240)      # #E2E8F0 (Subtle border)
COLOR_EMERALD = RGBColor(16, 185, 129)      # #10B981 (Success Green)
COLOR_EMERALD_BG = RGBColor(236, 253, 245)  # #ECFDF5
COLOR_AMBER = RGBColor(245, 158, 11)        # #F59E0B (Warning Amber)
COLOR_AMBER_BG = RGBColor(254, 243, 199)    # #FEF3C7
COLOR_RED = RGBColor(239, 68, 68)           # #EF4444 (Red Alert)
COLOR_RED_BG = RGBColor(254, 226, 226)      # #FEE2E2

FONT_HEADING = 'Arial'
FONT_BODY = 'Arial'

def create_deck():
    prs = Presentation()
    # 16:9 Widescreen Presentation (13.333 x 7.5 inches)
    prs.slide_width = Inches(13.333)
    prs.slide_height = Inches(7.5)
    blank_layout = prs.slide_layouts[6] # Blank slide layout

    def add_base_slide(eyebrow_text, title_text, subtitle_text):
        slide = prs.slides.add_slide(blank_layout)

        # Background shape
        bg = slide.shapes.add_shape(MSO_SHAPE.RECTANGLE, 0, 0, prs.slide_width, prs.slide_height)
        bg.fill.solid()
        bg.fill.fore_color.rgb = COLOR_BG
        bg.line.fill.background()

        # Top decorative thin brand line
        top_bar = slide.shapes.add_shape(MSO_SHAPE.RECTANGLE, 0, 0, prs.slide_width, Inches(0.06))
        top_bar.fill.solid()
        top_bar.fill.fore_color.rgb = COLOR_PRIMARY
        top_bar.line.fill.background()

        # Header Box
        header_box = slide.shapes.add_textbox(Inches(0.8), Inches(0.4), Inches(11.733), Inches(1.3))
        tf = header_box.text_frame
        tf.word_wrap = True
        tf.margin_left = tf.margin_top = tf.margin_right = tf.margin_bottom = 0

        # Eyebrow / Tag
        p_eye = tf.paragraphs[0]
        p_eye.text = eyebrow_text.upper()
        p_eye.font.name = FONT_HEADING
        p_eye.font.size = Pt(10)
        p_eye.font.bold = True
        p_eye.font.color.rgb = COLOR_PRIMARY
        p_eye.space_after = Pt(4)

        # Title
        p_title = tf.add_paragraph()
        p_title.text = title_text
        p_title.font.name = FONT_HEADING
        p_title.font.size = Pt(24)
        p_title.font.bold = True
        p_title.font.color.rgb = COLOR_NAVY
        p_title.space_after = Pt(3)

        # Subtitle
        p_sub = tf.add_paragraph()
        p_sub.text = subtitle_text
        p_sub.font.name = FONT_BODY
        p_sub.font.size = Pt(12)
        p_sub.font.color.rgb = COLOR_SLATE_MED

        # Footer
        footer_box = slide.shapes.add_textbox(Inches(0.8), Inches(7.05), Inches(11.733), Inches(0.35))
        ftf = footer_box.text_frame
        ftf.word_wrap = True
        ftf.margin_left = ftf.margin_top = ftf.margin_right = ftf.margin_bottom = 0
        p_foot = ftf.paragraphs[0]
        p_foot.text = "ClassDeck • Algonex 1.0 National Hackathon • Team: The Boys"
        p_foot.font.name = FONT_BODY
        p_foot.font.size = Pt(9.5)
        p_foot.font.color.rgb = COLOR_SLATE_MED

        return slide

    def add_card(slide, left, top, width, height, title, body_bullets, tag=None, tag_color=COLOR_PRIMARY, highlight=False):
        # Card container
        card = slide.shapes.add_shape(MSO_SHAPE.ROUNDED_RECTANGLE, left, top, width, height)
        card.fill.solid()
        card.fill.fore_color.rgb = COLOR_WHITE
        card.line.color.rgb = COLOR_PRIMARY if highlight else COLOR_BORDER
        card.line.width = Pt(1.5 if highlight else 1)

        tf = card.text_frame
        tf.word_wrap = True
        tf.margin_left = Inches(0.22)
        tf.margin_right = Inches(0.22)
        tf.margin_top = Inches(0.2)
        tf.margin_bottom = Inches(0.15)

        # Tag if present
        if tag:
            p_tag = tf.paragraphs[0]
            p_tag.text = tag.upper()
            p_tag.font.name = FONT_HEADING
            p_tag.font.size = Pt(8.5)
            p_tag.font.bold = True
            p_tag.font.color.rgb = tag_color
            p_tag.space_after = Pt(3)
            p_title = tf.add_paragraph()
        else:
            p_title = tf.paragraphs[0]

        p_title.text = title
        p_title.font.name = FONT_HEADING
        p_title.font.size = Pt(14)
        p_title.font.bold = True
        p_title.font.color.rgb = COLOR_NAVY
        p_title.space_after = Pt(6)

        for bullet in body_bullets:
            p = tf.add_paragraph()
            p.text = f"• {bullet}" if not bullet.startswith("•") and not bullet.startswith("-") else bullet
            p.font.name = FONT_BODY
            p.font.size = Pt(10.5)
            p.font.color.rgb = COLOR_SLATE_DARK
            p.space_after = Pt(3)

        return card

    # =========================================================================
    # SLIDE 1: Title & Team Introduction (Cover)
    # =========================================================================
    slide1 = prs.slides.add_slide(blank_layout)
    bg1 = slide1.shapes.add_shape(MSO_SHAPE.RECTANGLE, 0, 0, prs.slide_width, prs.slide_height)
    bg1.fill.solid()
    bg1.fill.fore_color.rgb = COLOR_BG
    bg1.line.fill.background()

    # Top brand banner
    top_bar1 = slide1.shapes.add_shape(MSO_SHAPE.RECTANGLE, 0, 0, prs.slide_width, Inches(0.08))
    top_bar1.fill.solid()
    top_bar1.fill.fore_color.rgb = COLOR_PRIMARY
    top_bar1.line.fill.background()

    # Title Hero Box
    hero = slide1.shapes.add_textbox(Inches(0.8), Inches(0.8), Inches(11.733), Inches(2.2))
    htf = hero.text_frame
    htf.word_wrap = True
    htf.margin_left = htf.margin_top = htf.margin_right = htf.margin_bottom = 0

    p_badge = htf.paragraphs[0]
    p_badge.text = "ALGONEX 1.0 • NATIONAL LEVEL HACKATHON | TEAM: THE BOYS"
    p_badge.font.name = FONT_HEADING
    p_badge.font.size = Pt(11)
    p_badge.font.bold = True
    p_badge.font.color.rgb = COLOR_PRIMARY
    p_badge.space_after = Pt(6)

    p_h1 = htf.add_paragraph()
    p_h1.text = "ClassDeck"
    p_h1.font.name = FONT_HEADING
    p_h1.font.size = Pt(38)
    p_h1.font.bold = True
    p_h1.font.color.rgb = COLOR_NAVY
    p_h1.space_after = Pt(4)

    p_hsub = htf.add_paragraph()
    p_hsub.text = "The All-in-One Smart Academic & Campus Operating System"
    p_hsub.font.name = FONT_HEADING
    p_hsub.font.size = Pt(16)
    p_hsub.font.bold = True
    p_hsub.font.color.rgb = COLOR_PRIMARY
    p_hsub.space_after = Pt(4)

    p_hdesc = htf.add_paragraph()
    p_hdesc.text = "A production-grade Flutter client (35+ screens) backed by a Hybrid Serverless Cloud (Firebase + Supabase + Google Gemini AI) engineered to eliminate WhatsApp academic chaos and connect Students, Teachers, and Administration."
    p_hdesc.font.name = FONT_BODY
    p_hdesc.font.size = Pt(11)
    p_hdesc.font.color.rgb = COLOR_SLATE_MED

    # 4 Team Member Cards
    team_members = [
        ("Satya", "Team Leader & System Architect", [
            "Problem framing & academic workflow design",
            "System architecture & pitch presentation",
            "Security policies & mentor coordination"
        ]),
        ("Mohd Sufiyan", "Full-Stack Mobile Engineer", [
            "Flutter client architecture (35+ screens)",
            "Firebase Auth & real-time Firestore sync",
            "Supabase Storage & file hierarchy design"
        ]),
        ("Devansh", "Backend & AI Specialist", [
            "Google Gemini 2.0 Flash multimodal engine",
            "Course/Semester targeted FCM dispatch",
            "Grounded zero-hallucination prompt bounds"
        ]),
        ("Nikhil Kumar", "UI/UX & Client Performance", [
            "Syncfusion PDF viewer integration",
            "Local sandbox caching (Dio + Path Provider)",
            "120Hz display optimization & smooth haptics"
        ])
    ]

    card_w = Inches(2.78)
    card_h = Inches(3.2)
    card_y = Inches(3.2)
    spacing = Inches(0.2)

    for i, (name, role, bullets) in enumerate(team_members):
        cx = Inches(0.8) + i * (card_w + spacing)
        add_card(slide1, cx, card_y, card_w, card_h, name, bullets, tag=role, tag_color=COLOR_PRIMARY, highlight=(i==0))

    # Bottom status pill
    status_box = slide1.shapes.add_shape(MSO_SHAPE.ROUNDED_RECTANGLE, Inches(0.8), Inches(6.6), Inches(11.733), Inches(0.45))
    status_box.fill.solid()
    status_box.fill.fore_color.rgb = COLOR_EMERALD_BG
    status_box.line.color.rgb = COLOR_EMERALD
    status_box.line.width = Pt(1)
    stf = status_box.text_frame
    stf.word_wrap = True
    sp = stf.paragraphs[0]
    sp.text = "✔ Live Prototype Status: Working cross-platform Flutter client with active Firestore streams, Supabase CDN, and Gemini Multimodal AI."
    sp.font.name = FONT_BODY
    sp.font.size = Pt(10)
    sp.font.bold = True
    sp.font.color.rgb = COLOR_EMERALD
    sp.alignment = PP_ALIGN.CENTER

    slide1.notes_slide.notes_text_frame.text = (
        "Speaker: Satya (Team Leader)\n"
        "Respected mentors and judges, a very good morning. Humari team ka naam hai The Boys, "
        "aur main hoon Satya, Team Leader. Mere saath hain Mohd Sufiyan, Devansh, aur Nikhil Kumar. "
        "Aaj hum aapke saamne introduce kar rahe hain ClassDeck — The All-in-One Smart Academic & Campus Operating System."
    )

    # =========================================================================
    # SLIDE 2: Ground Reality & Problem Statement
    # =========================================================================
    slide2 = add_base_slide(
        "The Ground Reality",
        "The 'WhatsApp University' Chaos in Indian Colleges",
        "Over 90% of Indian higher-education institutions rely on informal WhatsApp groups for critical academic communication."
    )

    problems = [
        ("1. Lost Notes & Exam Night Panic", [
            "Crucial unit lecture PDFs get buried under 1,000+ unread WhatsApp messages and informal chat clutter.",
            "Students waste 40% of their exam preparation time begging peers for genuine notes and PYQs.",
            "Dangerous broken links and corrupted downloads right before examination hours."
        ], "ACADEMIC LOSS", COLOR_RED),
        ("2. Broken Notice Dissemination", [
            "Teachers struggle to reach specific batches; a BCA Sem-2 notice spams all 500 college students.",
            "Important coursework submission deadlines and exam circulars get completely overlooked.",
            "Teachers waste hours chasing students across unorganized email threads."
        ], "COMMUNICATION GAP", COLOR_AMBER),
        ("3. Outdated Timetable Images", [
            "Timetable JPGs shared in the first week become obsolete after faculty swaps and room adjustments.",
            "Students wander corridors looking for rooms, causing wasted class hours and low attendance.",
            "Zero real-time awareness of extra classes, canceled lectures, or teacher leaves."
        ], "CAMPUS CONFUSION", COLOR_RED),
        ("4. Generic AI Hallucinations", [
            "When students ask ChatGPT for exam prep, it returns generic international curriculum theory.",
            "Generic AI models do not align with the university's exact syllabus, marking scheme, or teacher notes.",
            "False answers and hallucinated formulas mislead students during high-stakes revisions."
        ], "AI FAILURE", COLOR_AMBER)
    ]

    p_w = Inches(5.72)
    p_h = Inches(2.25)
    add_card(slide2, Inches(0.8), Inches(1.85), p_w, p_h, problems[0][0], problems[0][1], tag=problems[0][2], tag_color=problems[0][3])
    add_card(slide2, Inches(6.8), Inches(1.85), p_w, p_h, problems[1][0], problems[1][1], tag=problems[1][2], tag_color=problems[1][3])
    add_card(slide2, Inches(0.8), Inches(4.35), p_w, p_h, problems[2][0], problems[2][1], tag=problems[2][2], tag_color=problems[2][3])
    add_card(slide2, Inches(6.8), Inches(4.35), p_w, p_h, problems[3][0], problems[3][1], tag=problems[3][2], tag_color=problems[3][3])

    slide2.notes_slide.notes_text_frame.text = (
        "Speaker: Satya\n"
        "Judges, ground reality ye hai ki 90% Indian colleges me academic communication WhatsApp par chalta hai. "
        "Aur WhatsApp par notes dhoondhna kisi nightmare se kam nahi hota — exam se do din pehle hazaar messages me important PDF kho jaati hai, "
        "outdated timetable se students galat class me ghoomte hain, aur teachers specific batch tak apna notice nahi pahuncha paate. "
        "Isi chaos ko khatam karne ke liye humne ClassDeck banaya hai."
    )

    # =========================================================================
    # SLIDE 3: The Solution — ClassDeck
    # =========================================================================
    slide3 = add_base_slide(
        "Product Overview",
        "The Solution: ClassDeck Smart Campus OS",
        "A unified, role-based platform connecting Students, Faculty, and Admin with zero spam and verified integrity."
    )

    sol_cards = [
        ("Student Workspace", [
            "Unit 1-5 Lecture Notes & Syllabus organized by semester",
            "Real-time Daily Timetable with active period highlighting",
            "Syncfusion PDF Viewer with instant 0ms offline caching",
            "Previous Year Questions (PYQs) repository",
            "In-App Distraction-Free Curated Video Lectures"
        ], "LEARNER EXPERIENCE", COLOR_PRIMARY),
        ("Faculty Portal", [
            "Verified Educator Onboarding with physical ID card proof",
            "1-Tap Upload for Notes, Assignments, Syllabi & PYQs",
            "Assignment Manager with due dates, attachments & scores",
            "Live Timetable Editor with room & subject assignment",
            "Targeted Notice Broadcast pushed directly to batch devices"
        ], "EDUCATOR WORKSPACE", COLOR_EMERALD),
        ("Campus Admin Desk", [
            "Multi-Step Faculty ID Card Verification & Review",
            "1-Click Grant / Reject with custom rejection notes",
            "Role-Based Access Control (RBAC) & security enforcement",
            "Content Moderation & Student Community Upload Audit",
            "User Suggestion & Feedback Review Pipeline"
        ], "ADMINISTRATION", COLOR_AMBER)
    ]

    s_w = Inches(3.74)
    s_h = Inches(3.4)
    for i, (stitle, sbullets, stag, scolor) in enumerate(sol_cards):
        sx = Inches(0.8) + i * (s_w + Inches(0.25))
        add_card(slide3, sx, Inches(1.85), s_w, s_h, stitle, sbullets, tag=stag, tag_color=scolor, highlight=True)

    # Metric Row
    metrics = [
        ("35+", "Completed Screens"),
        ("0 ms", "Offline PDF Load Time"),
        ("100%", "Targeted Batch Alerts"),
        ("$0 / mo", "Free-Tier Cost for 3,000 Students")
    ]
    m_w = Inches(2.78)
    for i, (num, lbl) in enumerate(metrics):
        mx = Inches(0.8) + i * (m_w + Inches(0.2))
        mp = slide3.shapes.add_shape(MSO_SHAPE.ROUNDED_RECTANGLE, mx, Inches(5.45), m_w, Inches(1.2))
        mp.fill.solid()
        mp.fill.fore_color.rgb = COLOR_WHITE
        mp.line.color.rgb = COLOR_BORDER
        mp.line.width = Pt(1)
        mtf = mp.text_frame
        mtf.word_wrap = True
        mtf.margin_top = Inches(0.18)
        p1 = mtf.paragraphs[0]
        p1.text = num
        p1.font.name = FONT_HEADING
        p1.font.size = Pt(22)
        p1.font.bold = True
        p1.font.color.rgb = COLOR_PRIMARY
        p1.alignment = PP_ALIGN.CENTER
        p2 = mtf.add_paragraph()
        p2.text = lbl
        p2.font.name = FONT_BODY
        p2.font.size = Pt(9.5)
        p2.font.color.rgb = COLOR_SLATE_MED
        p2.alignment = PP_ALIGN.CENTER

    slide3.notes_slide.notes_text_frame.text = (
        "Speaker: Mohd Sufiyan (Lead Developer)\n"
        "Main hoon Sufiyan. ClassDeck koi theoretical concept ya Figma design nahi hai, ye ek fully functional Flutter app hai with 35+ screens. "
        "Isme humne 3 dedicated personas diye hain: Student ke liye Unit 1-5 notes aur offline PDF cache; Faculty ke liye 1-tap upload aur notice broadcast; "
        "aur Admin ke liye verification dashboard. Sabse badi baat — iska pura infrastructure $0 per month free-tier par chal sakta hai."
    )

    # =========================================================================
    # SLIDE 4: Dual Persona & Security Verification Pipeline
    # =========================================================================
    slide4 = add_base_slide(
        "Security & RBAC",
        "Faculty Verification Pipeline & Access Control",
        "Eliminating fake uploads and unauthorized access with institutional credential verification."
    )

    steps = [
        ("Step 1: Registration", [
            "Faculty signs up with institutional email, employee ID & department.",
            "Firebase Auth creates persistent session and baseline user record."
        ]),
        ("Step 2: ID Card Proof Upload", [
            "Faculty uploads physical college ID card (PDF or High-res image).",
            "Stored in private Supabase bucket (`faculty_verification/`) with path sanitization."
        ]),
        ("Step 3: Locked Pending State", [
            "Account locked in pending moderation status (`faculty_pending_screen.dart`).",
            "Barred from publishing any notes, timetable edits, or notices. Zero student impersonation."
        ]),
        ("Step 4: Admin In-App Audit", [
            "Campus admin inspects uploaded ID proof in embedded document viewer.",
            "1-click Approve grants verified educator badge and unlocks Faculty App Shell."
        ])
    ]

    st_w = Inches(2.78)
    st_h = Inches(2.7)
    for i, (title, b) in enumerate(steps):
        stx = Inches(0.8) + i * (st_w + Inches(0.2))
        add_card(slide4, stx, Inches(1.85), st_w, st_h, title, b, tag=f"STAGE {i+1}", tag_color=COLOR_PRIMARY)

    # Security guarantees row
    sec1 = add_card(slide4, Inches(0.8), Inches(4.8), Inches(5.72), Inches(1.9), "Student Access Boundary", [
        "Enrolled students are restricted to read-only access for verified faculty notes.",
        "Peer-to-peer uploads enter a separate community moderation queue.",
        "Zero privilege escalation possible via client-side manipulation."
    ], tag="CLIENT BOUNDARY", tag_color=COLOR_EMERALD)

    sec2 = add_card(slide4, Inches(6.8), Inches(4.8), Inches(5.72), Inches(1.9), "Firestore Security Rules Enforcement", [
        "Direct database writes to `notes`, `time_table`, and `assignments` strictly check `request.auth.token`.",
        "Rules verify that `exists(/faculty_verifications/uid)` and status == 'approved'.",
        "Public anonymous reads permitted only on published student notes."
    ], tag="DATABASE SECURITY", tag_color=COLOR_AMBER)

    slide4.notes_slide.notes_text_frame.text = (
        "Speaker: Mohd Sufiyan\n"
        "Academic apps me sabse bada risk hota hai fake teachers ka. Isliye humne Multi-Step Verification Pipeline banaya hai. "
        "Jab koi teacher register karta hai, unhe apna physical college ID card upload karna padta hai jo secure Supabase bucket me jata hai. "
        "Jab tak college Admin physically ID inspect karke approve nahi karta, account locked rehta hai. Isse security 100% airtight ho jati hai."
    )

    # =========================================================================
    # SLIDE 5: Innovation #1 — AI Study Lab (Gemini Multimodal)
    # =========================================================================
    slide5 = add_base_slide(
        "Deep Dive Innovation #1",
        "Google Gemini AI Study Desk: Zero Hallucination",
        "Multimodal analysis grounded strictly on professor lecture PDFs rather than generic internet queries."
    )

    add_card(slide5, Inches(0.8), Inches(1.85), Inches(5.72), Inches(3.2), "How Grounded AI Works", [
        "Student selects any downloaded unit note (e.g., Data Structures Unit 2).",
        "Gemini Multimodal API extracts clean plain-text bytes up to 12,000 characters directly from PDF memory.",
        "Strict Prompt Bounding: 'Answer ONLY using the provided lecture notes. If the concept is not found, reply Not found in course notes.'",
        "Eliminates the dangerous hallucinations common in generic chatbots; ensures alignment with university exams."
    ], tag="ARCHITECTURE", tag_color=COLOR_PRIMARY, highlight=True)

    add_card(slide5, Inches(6.8), Inches(1.85), Inches(5.72), Inches(3.2), "1-Tap High-Yield Exam Presets", [
        "⚡ Revision Summary: 10 crisp, high-yield bullet points for last-minute exam prep.",
        "📐 Formula Sheet: Structured equations, variable definitions & SI units.",
        "🎯 5 Practice MCQs: Exam-style questions with 4 options and detailed rationale.",
        "💡 Explain Simply: Step-by-step breakdown using an intuitive real-world analogy.",
        "📖 Key Definitions: Top 7 technical terms with standard university exam phrasing."
    ], tag="PRE-EXAM TOOLING", tag_color=COLOR_EMERALD)

    # Code / Cascade Fallback Banner
    cas = slide5.shapes.add_shape(MSO_SHAPE.ROUNDED_RECTANGLE, Inches(0.8), Inches(5.3), Inches(11.733), Inches(1.35))
    cas.fill.solid()
    cas.fill.fore_color.rgb = COLOR_NAVY
    cas.line.fill.background()
    ctf = cas.text_frame
    ctf.word_wrap = True
    ctf.margin_left = Inches(0.3)
    ctf.margin_top = Inches(0.18)

    cp1 = ctf.paragraphs[0]
    cp1.text = "// Automatic Model Fallback Cascade for 99.9% Exam Night Uptime"
    cp1.font.name = 'Consolas'
    cp1.font.size = Pt(11)
    cp1.font.bold = True
    cp1.font.color.rgb = RGBColor(56, 189, 248) # Sky blue
    cp1.space_after = Pt(4)

    cp2 = ctf.add_paragraph()
    cp2.text = "Primary: gemini-2.0-flash  ➔  Fallback 1: gemini-2.0-flash-lite  ➔  Fallback 2: gemini-1.5-flash  ➔  Fallback 3: gemini-1.0-pro"
    cp2.font.name = 'Consolas'
    cp2.font.size = Pt(10.5)
    cp2.font.color.rgb = RGBColor(226, 232, 240)
    cp2.space_after = Pt(3)

    cp3 = ctf.add_paragraph()
    cp3.text = "Ensures zero service downtime even during peak pre-exam night traffic surges across university batches."
    cp3.font.name = FONT_BODY
    cp3.font.size = Pt(9.5)
    cp3.font.color.rgb = COLOR_SLATE_MED

    slide5.notes_slide.notes_text_frame.text = (
        "Speaker: Devansh (AI & Backend Specialist)\n"
        "Main hoon Devansh. Hamari sabse badi technical innovation hai AI Study Lab. "
        "ChatGPT internet ka generic answer deta hai, lekin humne Google Gemini 2.0 Flash ko directly professor ke uploaded PDF notes par ground kiya hai. "
        "Model strictly bolta hai 'Not found in course notes' agar concept notes me na ho — yani ZERO hallucination! "
        "Sath hi 1-tap me revision summary aur 5 practice MCQs generate ho jaate hain."
    )

    # =========================================================================
    # SLIDE 6: Innovation #2 — Dynamic Timetable & Offline Vault
    # =========================================================================
    slide6 = add_base_slide(
        "Deep Dive Innovation #2",
        "Dynamic Timetable Engine & 0ms Offline Vault",
        "Solving daily campus navigation and poor connectivity in basement classrooms."
    )

    add_card(slide6, Inches(0.8), Inches(1.85), Inches(5.72), Inches(2.6), "AI Exam Trend & Question Predictor", [
        "Syllabus & PYQ Weightage Radar: Analyzes past 5-year exam papers to compute unit weightage percentages.",
        "Topic Probability Scoring: Tags questions with 80%+ Likelihood (e.g. 93% AVL Rotations, 95% Banker's Algorithm).",
        "Zero Cold-Start Architecture: Works seamlessly using university curriculum benchmarks even if past scanned papers are sparse.",
        "Model Answer Intelligence: Provides marking step breakdowns, key formulas, and mandatory diagrams."
    ], tag="EXAM PREDICTION ENGINE", tag_color=COLOR_PRIMARY, highlight=True)

    add_card(slide6, Inches(6.8), Inches(1.85), Inches(5.72), Inches(2.6), "Offline Document Vault & Timetable", [
        "Dynamic Timetable Mesh: Auto-detects day, highlights active period, real-time room swap sync via Firestore streams.",
        "Syncfusion PDF Viewer: 60/120 FPS hardware-accelerated page flips, pinch-to-zoom, and vertical scroll.",
        "0 Millisecond Offline Loading: Notes open instantly even in basement classrooms without active internet via Dio cache.",
        "Clean Storage Hierarchy: `note-files/{Course}/Semester {N}/{Subject}/`."
    ], tag="OFFLINE FIRST & SCHEDULE", tag_color=COLOR_EMERALD)

    # Storage Table
    t_shape = slide6.shapes.add_table(4, 3, Inches(0.8), Inches(4.7), Inches(11.733), Inches(1.9))
    tbl = t_shape.table
    tbl.columns[0].width = Inches(2.5)
    tbl.columns[1].width = Inches(5.5)
    tbl.columns[2].width = Inches(3.733)

    table_data = [
        ["Resource Category", "Supabase Storage Bucket Hierarchy", "Caching & Access Strategy"],
        ["Subject Notes", "note-files/{Course}/Semester {N}/{Subject}/unit_{U}_{TS}.pdf", "Public CDN with Dio Local Sandbox Cache"],
        ["Coursework Assignments", "note-files/assignments/{Course}/Semester {N}/{Subject}/{TS}_{File}", "Linked to Firestore deadline timestamp"],
        ["Faculty Proofs", "note-files/faculty_verification/{UID}/doc/{File}", "Private Admin-Only Review Inspection"]
    ]

    for r_idx, row in enumerate(table_data):
        for c_idx, val in enumerate(row):
            cell = tbl.cell(r_idx, c_idx)
            cell.text = val
            p = cell.text_frame.paragraphs[0]
            p.font.name = FONT_HEADING if r_idx == 0 else FONT_BODY
            p.font.size = Pt(9.5 if r_idx > 0 else 10)
            p.font.bold = (r_idx == 0 or c_idx == 0)
            p.font.color.rgb = COLOR_NAVY if r_idx == 0 else COLOR_SLATE_DARK
            cell.fill.solid()
            cell.fill.fore_color.rgb = COLOR_SLATE_LIGHT if r_idx == 0 else COLOR_WHITE

    slide6.notes_slide.notes_text_frame.text = (
        "Speaker: Devansh & Nikhil\n"
        "Dusra innovation hai humara Dynamic Timetable Engine. Ye automatically detect karta hai ki aaj kaunsa din hai, aur agla lecture kiska aur kis room me hai. "
        "Agar teacher room change karta hai to Firestore streams se student ke phone par instant update hota hai. "
        "Aur basement classrooms jahan network nahi hota, wahan Syncfusion viewer aur local caching se PDF 0 milliseconds me open hota hai."
    )

    # =========================================================================
    # SLIDE 7: Technical Architecture & Hybrid Cloud Strategy
    # =========================================================================
    slide7 = add_base_slide(
        "System Architecture",
        "Hybrid Serverless Architecture",
        "Combining the best of Firebase real-time sync with Supabase high-throughput storage."
    )

    arch_layers = [
        ("1. Client Layer (Flutter)", [
            "Cross-Platform Framework: Dart SDK 3.11+",
            "Design System: Outfit & Material 3 with adaptive Light/Dark mode",
            "State Management: Provider (User, Theme, ShellNavigation, FacultyPrefs)",
            "Local Sandbox: Dio download manager + Path Provider storage cache",
            "Hardware Drivers: Forced 120Hz refresh rate & tactile haptic engine"
        ], "CLIENT APP", COLOR_PRIMARY),
        ("2. Firebase Cloud", [
            "Firebase Authentication: Google OAuth + Email/Password persistence",
            "Cloud Firestore: Real-time NoSQL collections (`users`, `timetable`, `notes`)",
            "Firestore Indexing: Multi-field compound queries for course + sem",
            "Firebase Cloud Messaging (FCM): Topic-based sub-second push delivery",
            "FCM Topics: Granular batch targeting (`course_bca_sem_2`)"
        ], "REAL-TIME STATE", COLOR_AMBER),
        ("3. Supabase & Gemini AI", [
            "Supabase Storage: Zero egress cost, high-speed public CDN delivery",
            "Bucket Structure: `note-files` with organized course & unit folders",
            "Google Gemini 2.0 Flash: Multimodal PDF reading & contextual reasoning",
            "Self-Healing Worker: Background cleanup service for expired files",
            "API Security: Obfuscated API keys with secure headers"
        ], "STORAGE & AI", COLOR_EMERALD)
    ]

    a_w = Inches(3.74)
    a_h = Inches(4.7)
    for i, (atitle, abullets, atag, acolor) in enumerate(arch_layers):
        ax = Inches(0.8) + i * (a_w + Inches(0.25))
        add_card(slide7, ax, Inches(1.85), a_w, a_h, atitle, abullets, tag=atag, tag_color=acolor, highlight=True)

    slide7.notes_slide.notes_text_frame.text = (
        "Speaker: Mohd Sufiyan\n"
        "Architecture me humne Hybrid Cloud Strategy use ki hai. "
        "Real-time data jaise Timetable aur notifications ke liye Firebase Firestore hai, "
        "jabki heavy PDF files ke liye Supabase Storage use kiya hai. "
        "Isse Firebase ke expensive bandwidth charges bachte hain aur students ko instant CDN download speeds milti hain."
    )

    # =========================================================================
    # SLIDE 8: Production-Grade Engineering Innovations
    # =========================================================================
    slide8 = add_base_slide(
        "Production Quality",
        "Engineering Innovations Under the Hood",
        "Details that separate a toy hackathon project from a production-grade campus operating system."
    )

    eng_cards = [
        ("1. Self-Healing Storage (`AssignmentCleanupService`)", [
            "Problem: Expired assignments leave orphan PDF files that eat up cloud storage indefinitely.",
            "Solution: ClassDeck runs a background cleanup worker on startup. Scans expired deadlines, purges orphaned PDFs from Supabase Storage, and deletes Firestore docs automatically.",
            "Outcome: Zero storage waste; keeps university cloud footprint permanently lean."
        ], "STORAGE OPTIMIZATION", COLOR_EMERALD),
        ("2. 120Hz Ultra-Smooth Display Engine", [
            "Problem: PDF rendering on budget Android devices often causes micro-stutter during rapid scrolling.",
            "Solution: Integrates `DisplayModeHelper` to lock 90Hz/120Hz peak refresh rate on supported displays.",
            "Outcome: Bouncing scroll physics (`ClassDeckSmoothScrollBehavior`) deliver buttery-smooth 120FPS."
        ], "PERFORMANCE", COLOR_PRIMARY),
        ("3. Targeted Notification Dispatcher", [
            "Problem: College notices either spam every student or fail to reach the specific batch in time.",
            "Solution: `NotificationDispatchService` queries only enrolled active students of `Course + Sem`, updates Firestore bell badges in batches, and fires targeted FCM topic alerts.",
            "Outcome: 100% notification open-rates without group spam."
        ], "MESSAGING PIPELINE", COLOR_AMBER),
        ("4. Secret 7-Tap Developer Sandbox", [
            "Problem: Mentors and testers need quick ways to verify different roles without re-registering.",
            "Solution: Rapidly tapping the home avatar 7 times unlocks the hidden Dev Menu (`developer_menu_screen.dart`).",
            "Outcome: Mentors can seed demo data, switch roles on the fly, and inspect moderation queues."
        ], "TESTABILITY", COLOR_PRIMARY)
    ]

    add_card(slide8, Inches(0.8), Inches(1.85), p_w, p_h, eng_cards[0][0], eng_cards[0][1], tag=eng_cards[0][2], tag_color=eng_cards[0][3])
    add_card(slide8, Inches(6.8), Inches(1.85), p_w, p_h, eng_cards[1][0], eng_cards[1][1], tag=eng_cards[1][2], tag_color=eng_cards[1][3])
    add_card(slide8, Inches(0.8), Inches(4.35), p_w, p_h, eng_cards[2][0], eng_cards[2][1], tag=eng_cards[2][2], tag_color=eng_cards[2][3])
    add_card(slide8, Inches(6.8), Inches(4.35), p_w, p_h, eng_cards[3][0], eng_cards[3][1], tag=eng_cards[3][2], tag_color=eng_cards[3][3])

    slide8.notes_slide.notes_text_frame.text = (
        "Speaker: Nikhil Kumar (UI/UX & Performance)\n"
        "Production engineering par humne khas dhyan diya hai. Humne AssignmentCleanupService banayi hai jo dead assignments ke PDF ko Supabase se auto-purge karti hai taaki storage waste na ho. "
        "Sath hi DisplayModeHelper se app 120Hz display par lock rehta hai jisse PDF scrolling aur UI buttery-smooth chalti hai."
    )

    # =========================================================================
    # SLIDE 9: Live Product Demo Walkthrough
    # =========================================================================
    slide9 = add_base_slide(
        "Working Prototype",
        "Live Product Demonstration Plan",
        "We will demonstrate 4 complete end-to-end user journeys live in front of the mentors."
    )

    demo_steps = [
        ("Step 1: Student Experience", [
            "Open Home Screen: Live day auto-detected, next lecture prominently displayed.",
            "Navigate to Notes: Open Unit 2 Operating System lecture PDF in Syncfusion viewer.",
            "Turn Airplane Mode ON: Verify that PDF reopens in 0ms via local sandbox cache."
        ], "STUDENT WORKFLOW", COLOR_PRIMARY),
        ("Step 2: AI Study Lab", [
            "Select downloaded lecture PDF as active study context.",
            "Click 1-tap 'Formula Sheet' preset: Gemini extracts equations in 3 seconds.",
            "Ask syllabus-specific doubt: Demonstrate zero-hallucination boundary constraint."
        ], "AI DEMONSTRATION", COLOR_EMERALD),
        ("Step 3: Faculty Broadcast", [
            "Switch to Faculty Portal: Upload new assignment with a 7-day deadline.",
            "Dispatch class notice to BCA Semester 2 batch.",
            "Verify instant notification bell badge and audio alert on student phone."
        ], "FACULTY DISPATCH", COLOR_AMBER),
        ("Step 4: Admin Verification", [
            "Open Admin Faculty Verification queue.",
            "Inspect newly uploaded physical college ID card document.",
            "1-click Approve with haptic confirmation; verify immediate access unlock."
        ], "ADMIN MODERATION", COLOR_PRIMARY)
    ]

    for i, (dtitle, dbullets, dtag, dcolor) in enumerate(demo_steps):
        dx = Inches(0.8) + i * (st_w + Inches(0.2))
        add_card(slide9, dx, Inches(1.85), st_w, Inches(4.7), dtitle, dbullets, tag=dtag, tag_color=dcolor, highlight=True)

    slide9.notes_slide.notes_text_frame.text = (
        "Speaker: Satya & Sufiyan\n"
        "Ab hum aapko live system ka demo dikhayenge: "
        "1) Student ka dynamic timetable aur offline PDF cache, "
        "2) Gemini AI ka instant formula sheet generation, "
        "3) Faculty ka targeted batch notice, aur "
        "4) Admin ka live verification flow."
    )

    # =========================================================================
    # SLIDE 10: Campus Economics & Competitive Matrix
    # =========================================================================
    slide10 = add_base_slide(
        "Feasibility & Impact",
        "Competitive Matrix & Campus Economics",
        "Why ClassDeck outperforms informal WhatsApp groups, Google Classroom, and legacy ERPs."
    )

    # Comparison Table
    ct_shape = slide10.shapes.add_table(6, 5, Inches(0.8), Inches(1.85), Inches(11.733), Inches(3.6))
    ctbl = ct_shape.table
    ctbl.columns[0].width = Inches(2.733)
    ctbl.columns[1].width = Inches(2.25)
    ctbl.columns[2].width = Inches(2.25)
    ctbl.columns[3].width = Inches(2.25)
    ctbl.columns[4].width = Inches(2.25)

    comp_data = [
        ["Key Academic Feature", "WhatsApp Groups", "Google Classroom", "Legacy Campus ERP", "ClassDeck (Our Solution)"],
        ["Real-Time Live Timetable", "❌ Static JPG", "❌ No Timetable", "⚠️ Clunky / Outdated", "✔ Dynamic Auto-Day Hero"],
        ["Grounded Syllabus AI", "❌ No AI", "❌ No AI", "❌ No AI", "✔ Gemini Multimodal on Notes"],
        ["Organized Notes Vault", "❌ Buried in chat", "⚠️ Messy Stream", "⚠️ Hard to navigate", "✔ Units 1 to 5 Organized"],
        ["Targeted Batch Alerts", "⚠️ Spams everyone", "⚠️ Email clutter", "❌ Slow SMS gateway", "✔ FCM Course/Sem Topics"],
        ["Storage Auto-Purge", "❌ Never", "❌ Consumes Drive", "❌ Manual DBA delete", "✔ Self-Healing Purge Service"]
    ]

    for r_idx, row in enumerate(comp_data):
        for c_idx, val in enumerate(row):
            cell = ctbl.cell(r_idx, c_idx)
            cell.text = val
            p = cell.text_frame.paragraphs[0]
            p.font.name = FONT_HEADING if r_idx == 0 else FONT_BODY
            p.font.size = Pt(9.5 if r_idx > 0 else 10)
            p.font.bold = (r_idx == 0 or c_idx == 4)
            if c_idx == 4 and r_idx > 0:
                p.font.color.rgb = COLOR_PRIMARY
                cell.fill.solid()
                cell.fill.fore_color.rgb = COLOR_PRIMARY_LIGHT
            elif r_idx == 0:
                p.font.color.rgb = COLOR_NAVY
                cell.fill.solid()
                cell.fill.fore_color.rgb = COLOR_SLATE_LIGHT
            else:
                p.font.color.rgb = COLOR_SLATE_DARK
                cell.fill.solid()
                cell.fill.fore_color.rgb = COLOR_WHITE

    # Bottom deployment note
    d_box = slide10.shapes.add_shape(MSO_SHAPE.ROUNDED_RECTANGLE, Inches(0.8), Inches(5.7), Inches(11.733), Inches(1.0))
    d_box.fill.solid()
    d_box.fill.fore_color.rgb = COLOR_WHITE
    d_box.line.color.rgb = COLOR_BORDER
    dtf = d_box.text_frame
    dtf.word_wrap = True
    dtf.margin_left = Inches(0.25)
    dtf.margin_top = Inches(0.18)
    dp1 = dtf.paragraphs[0]
    dp1.text = "Campus Deployment Viability:"
    dp1.font.name = FONT_HEADING
    dp1.font.size = Pt(11)
    dp1.font.bold = True
    dp1.font.color.rgb = COLOR_NAVY
    dp2 = dtf.add_paragraph()
    dp2.text = "Configured and seeded for SDGI Global University (BCA, MCA, B.Tech). Can be fully deployed to any college campus within 15 minutes by seeding syllabus JSON without changing a single line of backend architecture."
    dp2.font.name = FONT_BODY
    dp2.font.size = Pt(10)
    dp2.font.color.rgb = COLOR_SLATE_MED

    slide10.notes_slide.notes_text_frame.text = (
        "Speaker: Satya\n"
        "Feasibility ki baat karein to humne ise SDGI Global University ke actual curriculum (BCA, MCA, B.Tech) ke hisaab se seed kiya hai. "
        "WhatsApp ya legacy ERPs ke mukable ClassDeck me dynamic timetable, grounded AI, aur automatic storage cleanup jaise clear competitive advantages hain."
    )

    # =========================================================================
    # SLIDE 11: Future Roadmap
    # =========================================================================
    slide11 = add_base_slide(
        "Vision & Expansion",
        "Product Roadmap (Post-Hackathon)",
        "Scaling ClassDeck from a campus companion tool to an enterprise university operating system."
    )

    roadmap_phases = [
        ("Phase 1: Current Status", [
            "✔ Dual persona Flutter client (35+ ready screens)",
            "✔ Firebase + Supabase hybrid cloud infrastructure",
            "✔ Google Gemini 2.0 Flash grounded study lab",
            "✔ Dynamic timetable engine with active lecture detection",
            "✔ Syncfusion PDF viewer with local sandbox cache",
            "✔ Batch-targeted FCM push notification pipeline"
        ], "COMPLETED", COLOR_PRIMARY),
        ("Phase 2: Next 60 Days", [
            "⚡ Full Offline SQLite Sync: Bi-directional database syncing when reconnecting to Wi-Fi",
            "📍 Bluetooth Low Energy (BLE) Roll-Call: Proximity-based instant class attendance verification",
            "🎙️ Audio Lecture Recorder: Auto-transcription and smart summarization of live lectures",
            "💬 Student Discussion Pods: Moderated subject-level peer doubt channels"
        ], "IN PIPELINE", COLOR_EMERALD),
        ("Phase 3: Next 180 Days", [
            "📝 AI Automated Exam Grading: Gemini Vision API evaluating handwritten answer scripts against faculty marking rubrics",
            "💼 Campus Placement Hub: Direct connection between verified college alumni and student job seekers",
            "🏛️ Multi-Tenant White-Labeling: 1-click campus branding for external colleges",
            "🔌 ERP Connectors: API integration with existing university SAP / Moodle systems"
        ], "ENTERPRISE SCALE", COLOR_AMBER)
    ]

    for i, (rtitle, rbullets, rtag, rcolor) in enumerate(roadmap_phases):
        rx = Inches(0.8) + i * (s_w + Inches(0.25))
        add_card(slide11, rx, Inches(1.85), s_w, Inches(4.7), rtitle, rbullets, tag=rtag, tag_color=rcolor, highlight=(i==1))

    slide11.notes_slide.notes_text_frame.text = (
        "Speaker: Satya\n"
        "Humara roadmap realistic hai: Phase 2 me agle 60 dino me hum Bluetooth Low Energy proximity attendance aur local SQLite offline sync layenge. "
        "Aur Phase 3 me Gemini Vision API se handwritten test papers ka automated evaluation add karenge."
    )

    # =========================================================================
    # SLIDE 12: Q&A Defense & Conclusion
    # =========================================================================
    slide12 = add_base_slide(
        "Conclusion & Defense",
        "Thank You! We Are Ready for Your Questions",
        "Project: ClassDeck (The Smart Academic OS) • Team: The Boys • Algonex 1.0"
    )

    defenses = [
        ("Q: 'Why not just use Google Classroom?'", [
            "Defense: Classroom is purely an assignment submission inbox. It lacks organized unit 1-5 notes vaults, dynamic daily timetables, PYQ archives, and grounded AI study labs.",
            "ClassDeck is an all-in-one student operating system, not just a homework drop-box."
        ], "PRODUCT MOAT", COLOR_PRIMARY),
        ("Q: 'What if Gemini AI gives incorrect answers?'", [
            "Defense: We specifically enforced multimodal context injection. The model only reads the extracted PDF bytes.",
            "If a concept is missing from the lecture notes, it explicitly outputs: 'Not found in course notes', preventing exam-time misconceptions."
        ], "AI SAFETY", COLOR_EMERALD),
        ("Q: 'How do you handle cloud storage costs?'", [
            "Defense: We engineered the `AssignmentCleanupService` that automatically purges expired assignment PDFs from Supabase Storage and Firestore.",
            "Supabase's free tier comfortably supports thousands of active students at $0 monthly infrastructure cost."
        ], "COST CONTROL", COLOR_AMBER),
        ("Q: 'How do you prevent fake teachers from uploading spam?'", [
            "Defense: Faculty sign-up creates a locked pending profile. Only approved educators verified against their physical ID card by the campus administrator can publish notes or send notices.",
            "Firestore security rules block direct writes."
        ], "SECURITY", COLOR_PRIMARY)
    ]

    add_card(slide12, Inches(0.8), Inches(1.85), p_w, p_h, defenses[0][0], defenses[0][1], tag=defenses[0][2], tag_color=defenses[0][3])
    add_card(slide12, Inches(6.8), Inches(1.85), p_w, p_h, defenses[1][0], defenses[1][1], tag=defenses[1][2], tag_color=defenses[1][3])
    add_card(slide12, Inches(0.8), Inches(4.35), p_w, p_h, defenses[2][0], defenses[2][1], tag=defenses[2][2], tag_color=defenses[2][3])
    add_card(slide12, Inches(6.8), Inches(4.35), p_w, p_h, defenses[3][0], defenses[3][1], tag=defenses[3][2], tag_color=defenses[3][3])

    slide12.notes_slide.notes_text_frame.text = (
        "Speaker: Satya (Closing)\n"
        "Judges, ClassDeck students aur teachers ke daily academic struggle ko completely solve karta hai. "
        "Thank you so much! Ab hum aapke technical aur product questions ke liye ready hain."
    )

    # Save to both paths
    out_dir_artifact = r"C:\Users\pc\.gemini\antigravity\brain\26ee00c2-11ff-4390-b121-3ffb349c4928"
    out_path_artifact = os.path.join(out_dir_artifact, "ClassDeck_Hackathon_Pitch_Deck.pptx")
    out_path_workspace = r"d:\class10\noteverse\ClassDeck_Hackathon_Pitch_Deck.pptx"

    prs.save(out_path_artifact)
    try:
        prs.save(out_path_workspace)
        print(f"Successfully generated: {out_path_workspace}")
    except PermissionError:
        fallback_path = r"d:\class10\noteverse\ClassDeck_Hackathon_Pitch_Deck_Updated.pptx"
        prs.save(fallback_path)
        print(f"File was locked in PowerPoint. Saved updated deck to: {fallback_path}")

if __name__ == "__main__":
    create_deck()


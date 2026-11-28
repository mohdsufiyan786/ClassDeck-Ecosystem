from reportlab.lib import colors
from reportlab.lib.pagesizes import A4
from reportlab.lib.styles import ParagraphStyle, getSampleStyleSheet
from reportlab.lib.units import cm
from reportlab.pdfgen import canvas
from reportlab.platypus import PageBreak, Paragraph, Spacer, Table, TableStyle


def draw_header_footer(c: canvas.Canvas, _: object) -> None:
    width, height = A4
    c.setFont("Helvetica", 8)
    c.setFillColor(colors.grey)
    c.drawString(2 * cm, height - 1.1 * cm, "IEEE Conference Style Manuscript (Student Draft)")
    c.drawRightString(width - 2 * cm, 1 * cm, f"Page {c.getPageNumber()}")


def draw_box(c: canvas.Canvas, x: float, y: float, w: float, h: float, title: str, fs: int = 8) -> None:
    c.setStrokeColor(colors.HexColor("#4A5568"))
    c.setFillColor(colors.HexColor("#EDF2F7"))
    c.roundRect(x, y, w, h, 6, stroke=1, fill=1)
    c.setFillColor(colors.black)
    c.setFont("Helvetica-Bold", fs)
    c.drawCentredString(x + (w / 2), y + (h / 2) - 2, title)


def draw_arrow(c: canvas.Canvas, x1: float, y1: float, x2: float, y2: float) -> None:
    c.setStrokeColor(colors.HexColor("#2D3748"))
    c.line(x1, y1, x2, y2)
    c.line(x2, y2, x2 - 5, y2 + 3)
    c.line(x2, y2, x2 - 5, y2 - 3)


def architecture_diagram(c: canvas.Canvas) -> None:
    width, height = A4
    c.setFont("Helvetica-Bold", 11)
    c.drawString(2 * cm, height - 3.2 * cm, "Fig. 1. NoteVerse System Architecture")
    y_top = height - 6 * cm
    draw_box(c, 2 * cm, y_top, 5 * cm, 1.1 * cm, "Mobile UI Layer")
    draw_box(c, 8 * cm, y_top, 5 * cm, 1.1 * cm, "State Layer (Provider)")
    draw_box(c, 14 * cm, y_top, 5 * cm, 1.1 * cm, "Service Layer")

    y_mid = height - 9 * cm
    draw_box(c, 3 * cm, y_mid, 4.5 * cm, 1.1 * cm, "Firebase Auth")
    draw_box(c, 8.3 * cm, y_mid, 4.5 * cm, 1.1 * cm, "Cloud Firestore")
    draw_box(c, 13.6 * cm, y_mid, 4.5 * cm, 1.1 * cm, "Supabase Storage")

    y_low = height - 12 * cm
    draw_box(c, 5.6 * cm, y_low, 4.8 * cm, 1.2 * cm, "Gemini AI Service")
    draw_box(c, 11.3 * cm, y_low, 4.8 * cm, 1.2 * cm, "Local File Cache")

    draw_arrow(c, 7.1 * cm, y_top + 0.55 * cm, 8 * cm, y_top + 0.55 * cm)
    draw_arrow(c, 13.1 * cm, y_top + 0.55 * cm, 14 * cm, y_top + 0.55 * cm)
    draw_arrow(c, 16.5 * cm, y_top, 16.0 * cm, y_mid + 1.1 * cm)
    draw_arrow(c, 10.5 * cm, y_top, 10.5 * cm, y_mid + 1.1 * cm)
    draw_arrow(c, 4.5 * cm, y_top, 5.0 * cm, y_mid + 1.1 * cm)
    draw_arrow(c, 10.5 * cm, y_mid, 8.0 * cm, y_low + 1.2 * cm)
    draw_arrow(c, 15.8 * cm, y_mid, 14.3 * cm, y_low + 1.2 * cm)

    c.setFont("Helvetica", 9)
    c.drawString(
        2 * cm,
        height - 13.5 * cm,
        "Data and control flow are separated to support scalability, fault isolation, and maintainable upgrades.",
    )


def flowchart_diagram(c: canvas.Canvas) -> None:
    width, height = A4
    c.setFont("Helvetica-Bold", 11)
    c.drawString(2 * cm, height - 3.2 * cm, "Fig. 2. PDF Upload and AI Study Flowchart")

    x = 7.3 * cm
    w = 6.5 * cm
    h = 1.0 * cm
    y = height - 5.2 * cm
    steps = [
        "User Sign-In",
        "Select Course and Semester",
        "Pick PDF + Metadata",
        "Upload to Supabase Storage",
        "Store Metadata in Firestore",
        "Download Note in Library",
        "Open AI Lab and Select PDF",
        "Extract Text with Gemini",
        "Chat / Summary Response",
    ]

    for i, step in enumerate(steps):
        draw_box(c, x, y - (i * 1.5 * cm), w, h, step, fs=8)
        if i < len(steps) - 1:
            draw_arrow(
                c,
                x + (w / 2),
                y - (i * 1.5 * cm),
                x + (w / 2),
                y - (i * 1.5 * cm) - 0.5 * cm,
            )

    c.setFont("Helvetica", 9)
    c.drawString(
        2 * cm,
        2.2 * cm,
        "Flow includes validation gates, cloud persistence, and context-aware AI response generation.",
    )


def section_paragraphs() -> dict[str, list[str]]:
    return {
        "I. INTRODUCTION": [
            "Digital learning ecosystems have become central to undergraduate education, yet practical study behavior remains fragmented across messaging groups, file-sharing links, and standalone AI tools. Students frequently report that lecture notes, revision material, and doubt-solving channels are available, but not integrated. This disconnect creates unnecessary switching overhead and increases cognitive load during exam preparation.",
            "The NoteVerse project is designed to solve this integration gap by offering a unified mobile application for academic content discovery, contribution, and AI-assisted learning. The platform does not treat AI as an isolated chatbot; instead, it embeds AI support directly into the student workflow where PDFs are uploaded, browsed, downloaded, and discussed in context.",
            "Unlike generic knowledge assistants, NoteVerse supports course-semester scoping, subject-wise filtering, and unit-tagged notes to preserve curriculum relevance. This paper documents the architecture, implementation logic, data flow, and evaluation observations from the current prototype, while aligning the write-up format with conventional conference manuscript structure.",
            "The core contribution is a practical architecture pattern for student apps that combines Flutter-based cross-platform interface design, cloud identity and metadata services, storage decoupling, and context-aware generative AI. The implementation demonstrates that meaningful educational utility can be achieved without over-engineering, provided module boundaries are explicit and service interactions are resilient to partial failures.",
        ],
        "II. PROBLEM STATEMENT AND OBJECTIVES": [
            "In many institutions, study resources are distributed through ad-hoc channels. As a result, students spend significant time searching for reliable versions of notes, previous-year questions, and supplemental media. The absence of structured indexing causes duplication and makes revision inefficient.",
            "A second challenge is the gap between static PDF content and dynamic understanding. Even when notes are available, students cannot instantly query difficult concepts in a contextual manner. General chatbots answer broadly, but may ignore the exact terminology and scope used in classroom material.",
            "The third challenge is contribution quality and data consistency. Student-uploaded resources often lack metadata such as course, semester, subject, and unit. Without normalized metadata, repository growth reduces discoverability over time.",
            "Therefore, the objective of NoteVerse is threefold: (1) provide a structured and searchable academic resource interface, (2) enable authenticated and metadata-complete uploads, and (3) support contextual AI interactions on downloaded notes. Additional objectives include modular maintainability, responsive UI under asynchronous operations, and deployment readiness on commodity cloud services.",
        ],
        "III. RELATED WORK": [
            "Educational content platforms commonly provide file repositories and announcements but often miss integrated revision assistance. Existing LMS tools prioritize administration workflows over student micro-interactions such as concept clarification from a selected page-level document.",
            "Recent AI education tools improve concept explanation quality, yet they typically operate without institution-specific context or curated note corpora. The lack of bounded context can produce answers that are correct in general but misaligned with prescribed syllabus sequencing.",
            "Hybrid systems that combine cloud document storage with conversational AI are emerging, but many implementations lack robust fallback behavior and transparent module decomposition. NoteVerse contributes by presenting a concrete service-oriented decomposition with explicit client-side state management and controlled AI context injection.",
            "The project also reflects practical lessons from modern mobile software engineering: separating binary storage from metadata persistence, modeling user profile completeness for authorization decisions, and introducing network-aware error messaging so that non-technical users can recover from common failures.",
        ],
        "IV. PROPOSED SYSTEM ARCHITECTURE": [
            "The NoteVerse architecture is organized into four layers: presentation layer, state management layer, service integration layer, and backend platforms. The presentation layer includes screens for Library, AI Lab, Upload Center, Profile, and auxiliary modules such as notification and e-learning views.",
            "State management is implemented with provider-based reactive containers. This approach keeps business state independent from widget rendering logic and simplifies cross-screen synchronization for theme, user profile, and interaction preferences. The app shell preserves screen states through an indexed stack model to avoid repeated screen initialization and accidental context loss.",
            "The service layer encapsulates external integrations. Authentication service handles session and identity lifecycle. Subject repository streams curriculum metadata with fallback to local defaults when cloud reads are unavailable. Storage service uploads PDF binaries to Supabase, while Firestore stores note metadata, uploader identity, and timestamps. Gemini service provides PDF text extraction, contextual Q&A, and summary generation with model fallback order.",
            "By decoupling storage and metadata responsibilities, the architecture improves scalability and operational clarity. Binary operations remain in object storage while query-heavy academic metadata remains in Firestore. This separation enables independent optimization of retrieval patterns and security policies.",
            "Figure 1 illustrates this architecture and highlights control/data channels among layers and cloud services.",
        ],
        "V. IMPLEMENTATION METHODOLOGY": [
            "Implementation follows iterative module completion. First, authentication and profile constraints are established so only eligible users access content workflows. Second, library navigation and subject filtering are enabled to create a stable discovery path. Third, upload workflow is implemented with form validation and progress overlays. Finally, AI Lab is integrated for context-aware revision support.",
            "The upload workflow enforces mandatory metadata before cloud write operations. Unit number parsing, subject selection validation, and category tagging reduce noisy entries. On successful upload, note metadata is committed to Firestore and user contribution counters are updated. This mechanism creates a measurable participation model.",
            "In AI Lab, users can initiate general chat or bind interactions to a selected cached PDF. When a PDF is selected, bytes are transmitted to Gemini for concise text extraction, capped by character budget for stable prompt size. Subsequent messages include chat history and optional extracted context, allowing targeted responses that remain concise and exam-focused.",
            "Error handling is normalized for common operational scenarios, including missing API keys, quota limits, timeouts, network failures, and unsupported model identifiers. Instead of exposing raw stack traces, user-facing messages provide actionable recovery guidance.",
            "Figure 2 presents the end-to-end flow from authenticated upload to AI-assisted study response generation.",
        ],
        "VI. MODULE DESCRIPTION": [
            "Library Module: Provides the student dashboard and entry points for Notes, Assignment, Syllabus, E-Learning, PYQs, and Timetable sections. It includes profile-aware personalization and notification indicators.",
            "Upload Center Module: Supports PDF selection, metadata entry, Supabase upload, and Firestore metadata persistence. It also displays progress status and completion feedback to maintain user confidence during longer uploads.",
            "AI Lab Module: Delivers an interactive tutor-like interface with chat bubbles, typing indicator, PDF context selection, and summary generation trigger. The design supports both beginner users and advanced learners through low-friction controls.",
            "Data and Utility Modules: Include file cache, note download helper, string normalization, haptic feedback abstraction, and constants/secrets management. These utilities reduce duplicated logic and improve cross-screen consistency.",
            "Developer and Maintenance Hooks: The application includes seed support and repository abstractions, enabling controlled expansion of subject datasets and easier debugging in pre-production environments.",
        ],
        "VII. RESULTS AND DISCUSSION": [
            "Functional testing across core screens indicates stable state transitions, predictable data writes, and practical response quality for PDF-grounded prompts. Students can move from content discovery to AI clarification without leaving the app, reducing tool-switching overhead.",
            "The architecture demonstrates resilience through controlled fallback patterns. When subject stream permissions fail or data is absent, local defaults preserve workflow continuity. Similarly, AI model fallback avoids complete feature loss when specific model identifiers are unavailable to a key.",
            "From a usability perspective, the guided upload flow and concise error messages reduce failed submissions. In AI Lab, contextual summarization is particularly useful for pre-exam revision because it compresses long notes into short bullet structures while preserving key terms.",
            "Observed limitations include dependency on external API quotas, variable output quality based on source PDF clarity, and absence of institution-level moderation tooling in the current build. These factors motivate the next stage of development focused on governance and reliability hardening.",
        ],
        "VIII. CONCLUSION AND FUTURE SCOPE": [
            "This paper presented NoteVerse as an integrated academic application that combines structured note management with context-aware generative AI. The system is built with production-relevant technologies and follows a modular architecture suitable for progressive enhancement.",
            "The current prototype validates that educational utility increases when discovery, contribution, and comprehension features operate in one continuous workflow. The architecture can scale from class-level use to departmental deployments with controlled policy upgrades.",
            "Future work will include role-based reviewer workflows, plagiarism-aware upload checks, multilingual support for regional classrooms, analytics dashboards for learning trends, and explainable response traces in AI interactions. A controlled user study with measurable learning outcomes is also planned to quantify pedagogical impact.",
        ],
        "ACKNOWLEDGEMENT": [
            "The authors express sincere gratitude to the project guide and faculty mentors for continuous guidance during architecture review, implementation decisions, and documentation refinement. The development process benefited significantly from iterative feedback provided by peers and test users."
        ],
    }


def build_pdf(output_path: str) -> None:
    from reportlab.platypus import SimpleDocTemplate

    doc = SimpleDocTemplate(
        output_path,
        pagesize=A4,
        rightMargin=1.7 * cm,
        leftMargin=1.7 * cm,
        topMargin=1.7 * cm,
        bottomMargin=1.7 * cm,
        title="NoteVerse: An AI-Enabled Academic Learning Platform",
        author="NoteVerse Student Team",
    )

    styles = getSampleStyleSheet()
    title_style = ParagraphStyle(
        "TitleCustom",
        parent=styles["Title"],
        fontName="Helvetica-Bold",
        fontSize=15,
        leading=18,
        alignment=1,
        spaceAfter=8,
    )
    author_style = ParagraphStyle(
        "AuthorCustom",
        parent=styles["Normal"],
        fontSize=9,
        leading=12,
        alignment=1,
        spaceAfter=7,
    )
    heading_style = ParagraphStyle(
        "HeadingCustom",
        parent=styles["Heading2"],
        fontName="Helvetica-Bold",
        fontSize=10.5,
        leading=13,
        spaceBefore=8,
        spaceAfter=5,
    )
    body_style = ParagraphStyle(
        "BodyCustom",
        parent=styles["Normal"],
        fontSize=9.2,
        leading=12.8,
        alignment=4,
        spaceAfter=4,
    )

    story = []
    story.append(
        Paragraph(
            "NoteVerse: A Unified AI-Enabled Mobile Platform for Academic Notes Management and Context-Aware Learning Support",
            title_style,
        )
    )
    story.append(
        Paragraph(
            "Student Name<super>1</super>, Student Name<super>2</super>, Project Guide<super>3</super><br/>"
            "<super>1,2</super>Department of Computer Science and Engineering, Your College Name, Your City, India<br/>"
            "<super>3</super>Assistant Professor, Department of Computer Science and Engineering, Your College Name, Your City, India<br/>"
            "email1@example.com, email2@example.com, guide@example.com",
            author_style,
        )
    )

    abstract = (
        "<b>Abstract—</b>This paper presents NoteVerse, a mobile-first academic platform developed to integrate "
        "resource discovery, structured note contribution, and context-aware AI assistance in a single workflow. "
        "The system is implemented in Flutter and combines Firebase Authentication, Cloud Firestore, Supabase Storage, "
        "and Gemini-based language intelligence. Students can discover course-aligned resources, upload notes with "
        "normalized metadata, and obtain targeted explanations and summaries from downloaded PDFs through an AI Lab interface. "
        "A modular service architecture with provider-based state management improves maintainability and enables clear "
        "separation between presentation, state, and backend integrations. The platform further includes resilience features "
        "such as local subject fallbacks, model fallback ordering, and user-centric error normalization. Prototype evaluation "
        "shows improved continuity between study material access and doubt resolution, reducing context switching during revision. "
        "The design demonstrates a practical architecture blueprint for educational institutions seeking to deploy low-cost, "
        "scalable, and student-centric AI learning applications."
    )
    story.append(Paragraph(abstract, body_style))
    story.append(
        Paragraph(
            "<b>Keywords—</b>EdTech, Flutter, Firebase, Supabase, Generative AI, Mobile Learning, Notes Management, Context-Aware Tutoring",
            body_style,
        )
    )

    for section, paragraphs in section_paragraphs().items():
        story.append(Paragraph(section, heading_style))
        for p in paragraphs:
            story.append(Paragraph(p, body_style))
        if section == "IV. PROPOSED SYSTEM ARCHITECTURE":
            story.append(PageBreak())
            story.append(Spacer(1, 14))
            story.append(
                Paragraph(
                    "The following architecture and process diagrams summarize the deployed component interactions and runtime workflow.",
                    body_style,
                )
            )
            story.append(Spacer(1, 500))
        if section == "VI. MODULE DESCRIPTION":
            table_data = [
                ["Module", "Primary Responsibility", "Technology Touchpoints"],
                ["Library", "Resource discovery and navigation", "Flutter UI, Firestore queries, Notifications stream"],
                ["Upload Center", "PDF contribution with metadata", "File Picker, Supabase Storage, Firestore writes"],
                ["AI Lab", "Contextual Q&A and summarization", "Gemini API, local cache, chat history model"],
                ["Profile", "Identity and preference management", "Firebase Auth, user provider state"],
            ]
            table = Table(table_data, colWidths=[3.2 * cm, 6.8 * cm, 7.0 * cm])
            table.setStyle(
                TableStyle(
                    [
                        ("BACKGROUND", (0, 0), (-1, 0), colors.HexColor("#CBD5E0")),
                        ("TEXTCOLOR", (0, 0), (-1, 0), colors.black),
                        ("FONTNAME", (0, 0), (-1, 0), "Helvetica-Bold"),
                        ("FONTSIZE", (0, 0), (-1, -1), 8.5),
                        ("GRID", (0, 0), (-1, -1), 0.5, colors.HexColor("#A0AEC0")),
                        ("VALIGN", (0, 0), (-1, -1), "TOP"),
                        ("LEFTPADDING", (0, 0), (-1, -1), 5),
                        ("RIGHTPADDING", (0, 0), (-1, -1), 5),
                    ]
                )
            )
            story.append(Spacer(1, 5))
            story.append(table)
            story.append(Spacer(1, 8))

    story.append(Paragraph("REFERENCES", heading_style))
    refs = [
        "[1] Flutter Team, \"Flutter Documentation,\" 2026. [Online]. Available: https://docs.flutter.dev/",
        "[2] Google, \"Firebase Documentation,\" 2026. [Online]. Available: https://firebase.google.com/docs",
        "[3] Supabase, \"Storage Documentation,\" 2026. [Online]. Available: https://supabase.com/docs/guides/storage",
        "[4] Google AI, \"Gemini API Documentation,\" 2026. [Online]. Available: https://ai.google.dev/",
        "[5] M. Fowler, Patterns of Enterprise Application Architecture, Addison-Wesley, 2002.",
        "[6] E. Gamma et al., Design Patterns: Elements of Reusable Object-Oriented Software, Addison-Wesley, 1994.",
        "[7] J. Nielsen, Usability Engineering, Morgan Kaufmann, 1993.",
        "[8] A. Dix, J. Finlay, G. D. Abowd, and R. Beale, Human-Computer Interaction, 3rd ed., Pearson, 2004.",
    ]
    for ref in refs:
        story.append(Paragraph(ref, body_style))

    def on_first_page(c: canvas.Canvas, d: object) -> None:
        draw_header_footer(c, d)

    def on_later_pages(c: canvas.Canvas, d: object) -> None:
        draw_header_footer(c, d)
        if c.getPageNumber() == 2:
            architecture_diagram(c)
            flowchart_diagram(c)

    doc.build(story, onFirstPage=on_first_page, onLaterPages=on_later_pages)


if __name__ == "__main__":
    build_pdf("NoteVerse_Research_Paper_Standard_IEEE.pdf")
    print("Generated: NoteVerse_Research_Paper_Standard_IEEE.pdf")

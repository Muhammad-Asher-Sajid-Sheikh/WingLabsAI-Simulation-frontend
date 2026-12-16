"""Adds ready-made Aerodynamics / Airplane courses (lessons, quiz questions, project labs).

No Gemini key needed, runs in a few seconds, safe to run again (existing courses are skipped).

    python -m scripts.seed_aero
"""
import random

from sqlalchemy import select

from app.db.session import SessionLocal
from app.models.course import Course, Module, Page
from app.models.project import Project
from app.models.quiz import Question
from app.services.notes_service import slugify
from app.utils.hashing import question_hash


def lesson(title, body, *questions):
    return title, body.strip(), questions


def mcq(question, right, wrong1, wrong2, wrong3, why):
    return question, right, [wrong1, wrong2, wrong3], why


COURSES = [
    (
        "Introduction to Aerodynamics",
        "How air moves around an airplane: the four forces, pressure, lift and drag.",
        [
            ("Forces of Flight", [
                lesson("The Four Forces", """
Every airplane in flight is acted on by **four forces**.

- **Lift** acts at right angles to the airflow and mainly holds the airplane up.
- **Weight** is gravity pulling it down.
- **Thrust** from the engine or propeller pushes it forward.
- **Drag** is the air's resistance, acting backwards.

## Balance
In straight, level flight at constant speed, **lift equals weight** and **thrust equals drag** (to a good approximation). If thrust becomes larger than drag, the airplane speeds up.

## Key takeaway
Unbalanced forces change the speed or direction of flight.
""",
                    mcq("In steady level flight, which pair of forces is balanced?", "Lift and weight", "Lift and drag", "Thrust and weight", "Drag and weight", "Lift and weight act in opposite directions and cancel."),
                    mcq("Which force acts opposite to the direction of motion through the air?", "Drag", "Lift", "Thrust", "Weight", "Drag is the air's resistance.")),
                lesson("Air Pressure and Bernoulli", """
Air has **pressure**, and it has **density** (mass per volume).

**Bernoulli's principle** says that along a streamline, in smooth low-speed flow, when air speeds up its static pressure goes down.

## On a wing
Air flowing over the top of a lifting wing moves faster, so the pressure there is lower than underneath. That pressure difference pushes the wing up.

A wing also **turns the air downward**. By Newton's third law, the air pushes the wing up. Both are descriptions of the same physical effect.

> A common myth says air above and below must meet again at the back at the same time. It does not.
""",
                    mcq("In Bernoulli's principle, faster flow along a streamline means:", "Lower static pressure", "Higher static pressure", "Higher air temperature only", "No change in pressure", "Speed and static pressure trade off."),
                    mcq("Besides the pressure difference, lift can be explained by the wing:", "Deflecting air downward", "Heating the air", "Making air lighter than the wing", "Forcing both streams to meet at the same time", "Pushing air down produces an upward reaction.")),
            ]),
            ("Lift and Drag", [
                lesson("The Lift Equation", """
Lift can be calculated with:

`L = 1/2 x rho x V^2 x S x CL`

- `rho` air density
- `V` true airspeed
- `S` wing area
- `CL` lift coefficient (depends on wing shape and angle of attack)

## Why speed matters
Lift depends on **V squared**. Double the speed and, with everything else the same, lift becomes **four times** larger.

## Example
At high altitude the air is thinner, so the airplane needs a higher true airspeed to make the same lift.
""",
                    mcq("If airspeed doubles and everything else stays the same, lift becomes:", "Four times larger", "Two times larger", "Half", "Unchanged", "Lift is proportional to speed squared."),
                    mcq("In the lift equation, S stands for:", "Wing area", "Airspeed", "Air density", "Stall angle", "S is the reference wing area.")),
                lesson("Types of Drag", """
Total drag has two main parts.

## Parasite drag
Caused by the shape and surface of the airplane (form drag, skin friction, interference). It **increases** as speed increases.

## Induced drag
A by-product of making lift, linked to **wingtip vortices**. It is large at low speed and **decreases** as speed increases.

## Best speed
Total drag is lowest near the speed where induced and parasite drag are equal. That is where the lift-to-drag ratio is highest.
""",
                    mcq("Which drag is largest at low speed?", "Induced drag", "Parasite drag", "Skin friction drag", "Form drag", "Induced drag grows at low speed and high lift coefficient."),
                    mcq("Wingtip vortices are mainly linked to:", "Induced drag", "Skin friction", "Engine thrust", "Weight", "They are a by-product of lift.")),
            ]),
        ],
        ("Lift calculator", "Write a small program (any language) that takes air density, speed, wing area and CL and prints the lift in newtons. Show a table for 5 different speeds and explain the pattern you see."),
    ),
    (
        "Airplane Parts and Flight Controls",
        "The main parts of an airplane and how a pilot controls pitch, roll and yaw.",
        [
            ("Airplane Structure", [
                lesson("Main Parts of an Airplane", """
- **Fuselage**: the body that carries crew, passengers and cargo.
- **Wings**: produce most of the lift and often store fuel.
- **Empennage (tail)**: horizontal and vertical stabilizers for stability.
- **Powerplant**: engine (and propeller) that provides thrust.
- **Landing gear**: supports the airplane on the ground.

## Stability
The horizontal stabilizer steadies the nose up and down. The vertical stabilizer steadies the nose left and right.
""",
                    mcq("Which part produces most of the lift?", "Wings", "Fuselage", "Landing gear", "Vertical stabilizer", "Wings are the main lifting surfaces."),
                    mcq("The tail section of an airplane is also called the:", "Empennage", "Fuselage", "Powerplant", "Nacelle", "Empennage is the tail assembly.")),
                lesson("Flaps and Slats", """
**High-lift devices** let an airplane fly slower for take-off and landing.

- **Flaps** sit on the back (trailing edge) of the wing. They increase camber, giving more lift and more drag.
- **Slats** sit on the front (leading edge). They let the wing reach a higher angle of attack before stalling.

## Why it helps
A lower stall speed means shorter take-off and landing distances.
""",
                    mcq("Where are flaps located?", "On the trailing edge of the wing", "On the nose", "On the leading edge of the wing", "Under the engine", "Flaps are at the back of the wing."),
                    mcq("The main benefit of flaps during landing is:", "A lower stall speed", "A higher cruise speed", "Less drag", "More fuel capacity", "They add lift so the airplane can fly slower.")),
            ]),
            ("Flight Controls", [
                lesson("Ailerons, Elevator and Rudder", """
An airplane rotates around three axes.

| Control | Motion | Axis |
|---|---|---|
| Ailerons | Roll | Longitudinal |
| Elevator | Pitch | Lateral |
| Rudder | Yaw | Vertical |

The **control stick or yoke** moves the ailerons and elevator. The **pedals** move the rudder.
""",
                    mcq("Which control surface mainly controls roll?", "Ailerons", "Elevator", "Rudder", "Flaps", "Ailerons move in opposite directions to roll."),
                    mcq("The rudder controls:", "Yaw", "Pitch", "Roll", "Thrust", "The rudder turns the nose left or right.")),
                lesson("How an Airplane Turns", """
An airplane turns mainly by **banking**.

1. The pilot uses the ailerons to bank the wings.
2. Lift tilts with the wings, and its sideways part pulls the airplane around the turn.
3. The rudder keeps the turn **coordinated**.
4. Because only part of the lift now holds up the weight, a little back pressure (elevator) is needed to keep height.
""",
                    mcq("What mainly pulls an airplane around a turn?", "The horizontal part of lift", "The rudder alone", "Engine thrust", "Weight", "Banking tilts the lift vector."),
                    mcq("In a level turn, the pilot usually needs:", "A little more lift", "No lift", "Less lift", "Zero thrust", "The vertical part of lift must still equal weight.")),
            ]),
        ],
        ("Label and explain an airplane", "Draw an airplane (by hand or digitally), label at least 8 parts and describe what each does. Then explain step by step how the controls are used to make a level left turn."),
    ),
    (
        "Airfoils and Wing Design",
        "Airfoil shape, angle of attack, stall and how wing shape affects performance.",
        [
            ("Airfoils", [
                lesson("Parts of an Airfoil", """
An **airfoil** is the cross-section shape of a wing.

- **Leading edge**: the front.
- **Trailing edge**: the back.
- **Chord line**: straight line from leading edge to trailing edge.
- **Camber line**: line halfway between upper and lower surfaces.
- **Thickness**: distance between the two surfaces.

A **symmetric** airfoil has no camber and makes no lift at zero angle of attack.
""",
                    mcq("The straight line from leading edge to trailing edge is the:", "Chord line", "Camber line", "Span", "Streamline", "This defines the chord."),
                    mcq("At zero angle of attack, a symmetric airfoil produces:", "No lift", "Maximum lift", "Negative thrust", "A stall", "Top and bottom flows are mirror images.")),
                lesson("Angle of Attack and Stall", """
The **angle of attack** is the angle between the chord line and the oncoming air.

Increasing it increases lift, up to the **critical angle** (often about 15 to 18 degrees for a simple wing). Beyond it the flow separates from the upper surface and lift drops: this is a **stall**.

## Recovery
Lower the nose to reduce the angle of attack, add power as needed, and level the wings.

> A stall can happen at any speed if the critical angle is exceeded.
""",
                    mcq("A wing stalls when it:", "Exceeds the critical angle of attack", "Runs out of fuel", "Flies too high only", "Has its engine stop", "A stall is an aerodynamic condition, not an engine one."),
                    mcq("The first action in stall recovery is to:", "Reduce the angle of attack", "Pull the nose up", "Extend the landing gear", "Switch off the engine", "Lowering the nose restores smooth flow.")),
            ]),
            ("Wing Design", [
                lesson("Aspect Ratio", """
**Span** is the distance from wingtip to wingtip.

`Aspect ratio = span^2 / wing area`

- **High aspect ratio** (long, thin wings, like gliders): less induced drag, very efficient.
- **Low aspect ratio** (short, wide wings, like fighters): more induced drag, but strong and able to roll quickly.

## Example
Span 10 m and area 20 m2 gives an aspect ratio of 5.
""",
                    mcq("A wing with 10 m span and 20 m2 area has aspect ratio:", "5", "2", "0.5", "200", "10 squared is 100, divided by 20."),
                    mcq("Gliders use long thin wings mainly to reduce:", "Induced drag", "Weight", "Thrust", "Air density", "High aspect ratio lowers induced drag.")),
                lesson("Wing Shapes", """
- **Rectangular**: simple to build, gentle stall behaviour.
- **Tapered**: lighter and more efficient.
- **Elliptical**: theoretically the lowest induced drag, but hard to build.
- **Swept**: delays shock wave effects at high speed, used on jet airliners.
- **Delta**: triangular, suited to supersonic flight.
""",
                    mcq("Swept wings are mainly used to:", "Delay compressibility effects at high speed", "Lower stall speed", "Increase parasite drag", "Make building cheaper", "Sweep delays shock waves."),
                    mcq("Which wing shape has theoretically the lowest induced drag?", "Elliptical", "Rectangular", "Delta", "Swept", "It gives an elliptical lift distribution.")),
            ]),
        ],
        ("Design your own wing", "Choose a mission (glider, trainer or jet). Pick a span, area and wing shape, calculate the aspect ratio, and justify each choice."),
    ),
]


def main() -> None:
    db = SessionLocal()
    try:
        for title, description, modules, (project_title, project_brief) in COURSES:
            slug = slugify(title)
            if db.scalar(select(Course.id).where(Course.slug == slug)) is not None:
                print(f"skip (already there): {title}")
                continue
            course = Course(slug=slug, title=title, description=description, is_published=True)
            db.add(course)
            db.flush()
            for m_order, (module_title, lessons) in enumerate(modules, start=1):
                module = Module(course_id=course.id, title=module_title, order=m_order)
                db.add(module)
                db.flush()
                for p_order, (page_title, body, questions) in enumerate(lessons, start=1):
                    page = Page(module_id=module.id, title=page_title, slug=slugify(page_title), content_md=body, order=p_order)
                    db.add(page)
                    db.flush()
                    for text, right, wrong, why in questions:
                        digest = question_hash(text)
                        if db.scalar(select(Question.id).where(Question.content_hash == digest)) is not None:
                            continue
                        options = [right, *wrong]
                        random.shuffle(options)
                        db.add(Question(
                            course_id=course.id, page_id=page.id, topic=page_title, difficulty=1,
                            question_text=text, options=options, correct_index=options.index(right),
                            explanation=why, content_hash=digest,
                        ))
            db.add(Project(
                course_id=course.id, title=project_title, brief=project_brief, difficulty=1,
                rubric=[{"criterion": "Correctness", "max": 60}, {"criterion": "Explanation", "max": 40}],
            ))
            db.commit()
            print(f"added: {title}")
    finally:
        db.close()


if __name__ == "__main__":
    main()

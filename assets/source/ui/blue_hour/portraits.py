#!/usr/bin/env python3
"""Four original bust expressions based on the layered cobie.svg illustration.
The master drawing is itself shipped, just like each of the smaller portraits.
"""
from pathlib import Path

TARGET = Path(__file__).resolve().parents[3] / "ui" / "blue_hour"
hero = (TARGET / "cobie.svg").read_text()
defs = hero[hero.index("<defs>"):hero.index("<!-- Double-breasted")]
head = hero[hero.index("<!-- Wind lifts"):hero.index("<!-- Rain beads")]
back = """<path fill="#281823" stroke="#111023" stroke-width="15" d="M266 535L351 728Q397 791 509 807Q599 799 645 763L711 565Z"/>
<path fill="#ad3422" d="M323 669L350 727Q439 837 627 768L647 669Z"/>
<path fill="#11172a" d="M319 685Q471 812 657 704L644 760Q562 823 436 793Q344 762 319 685Z"/>
<path fill="#ff5940" d="M342 720Q442 827 651 727Q602 781 515 786Q412 784 342 720Z"/>
<path fill="url(#gold)" stroke="#081421" stroke-width="10" d="M516 768L562 765L570 807L524 815Z"/>"""
reactions = {
    "ready": "",
    "grit": """
<!-- Lowered brows, curled lip, a close bite. -->
<path fill="#d45421" stroke="#491821" stroke-width="9" d="M416 180Q492 203 545 199Q595 197 635 261L605 285Q557 263 550 236Q528 252 482 228L493 223ZM674 251Q684 189 756 170L739 192Q775 181 794 194Q730 212 696 259Z"/>
<path fill="#ffdc5b" d="M456 198Q532 228 562 202Q604 220 616 241Q563 218 563 228Q522 252 456 198ZM693 214L748 187L728 202L763 192L714 218L684 245Z"/>
<path fill="#e07026" d="M469 481Q472 527 518 549Q542 645 607 667Q687 704 752 584L748 543Z"/>
<path fill="#311526" d="M488 488Q552 522 613 535L720 501L761 542Q731 681 605 646Q571 625 557 604L555 620L520 543Z"/>
<path fill="#fff0c3" d="M520 537Q560 512 625 556Q676 554 710 516L744 538L731 560L653 579L556 565ZM561 577L660 592L728 574Q693 653 606 632Z"/>
<path fill="#ad6141" d="M597 556L610 581L616 559ZM660 558L671 586L675 549ZM622 583L648 597L643 617L632 597Z"/>
<path fill="#fffef2" d="M566 541Q603 555 643 560Q653 564 681 549Q643 581 566 541ZM572 585L635 593L618 599Z"/>
<path fill="#ff963a" d="M570 629Q596 657 650 664L616 670L634 675Q577 675 570 629Z"/>
""",
    "hurt": """
<!-- Split lens and crossed tape. -->
<path fill="#571c1f" d="M378 316L431 391L510 431L421 399Z"/>
<path fill="#e5feff" d="M487 249L501 302L482 334L538 365L496 353L516 383L498 382L491 436L479 377L441 411L463 373L412 363L470 354L436 332L472 342L483 315L469 307Z"/>
<path fill="#a9eaeb" d="M470 353L541 313L501 344L569 328L533 348L516 341ZM485 373L533 410L515 381L546 397Z"/>
<path fill="#4a1833" d="M160 315L204 274L323 378L282 425ZM176 394L286 270L333 316L213 436Z"/>
<path fill="#e0b37b" d="M163 309L204 279L315 374L282 410Z"/>
<path fill="#ffdf96" d="M176 388L287 274L323 311L210 425Z"/>
<path fill="#fff2bc" d="M181 381L276 289L273 303L193 389Z"/>
<g fill="#9d582b"><circle cx="282" cy="302" r="6"/><circle cx="296" cy="314" r="5"/><circle cx="206" cy="385" r="5"/><circle cx="215" cy="395" r="5"/></g>
<path fill="#211523" d="M501 541L720 529L760 548L714 614Q662 622 633 643Q517 661 501 541Z"/>
<path fill="#fff0c2" d="M510 547Q542 572 566 566Q673 588 714 541L735 562L685 586L581 598L551 585L557 606L601 611L685 598L716 585L705 606Q653 610 627 628Q529 655 510 547Z"/>
<path fill="#651d26" d="M584 575L601 596L608 578ZM616 605L620 628L635 602Z"/>
<path fill="#49c8d6" stroke="#09204b" stroke-width="8" d="M341 423Q274 477 321 502Q368 518 341 423ZM375 451Q364 510 398 499Q421 482 375 451Z"/>
<path fill="#ddfef4" d="M334 448Q302 475 329 486Z"/>
""",
    "fetch": """
<!-- A full mouth. -->
<path fill="#341121" d="M494 476Q528 654 649 685Q767 682 790 491L728 477L655 516Z"/>
<circle cx="657" cy="605" r="131" fill="#251628"/>
<circle cx="657" cy="605" r="121" fill="url(#gold)" stroke="#ffdc41" stroke-width="4"/>
<path fill="#ffe631" d="M553 566Q625 445 717 507Q768 547 769 604L719 646L688 641L627 675Q509 675 553 566Z"/>
<path fill="#fff490" d="M554 554Q601 459 715 503L669 501L638 518L608 516L601 536Z"/>
<path fill="#c37316" d="M551 668Q686 737 766 642Q718 744 627 718Q577 702 551 668Z"/>
<path fill="#fffad3" d="M542 558Q685 537 621 720L601 714Q672 557 537 574ZM684 487Q632 651 775 617L771 635Q617 660 664 485Z"/>
<path fill="#ffda72" stroke="#57231d" stroke-width="8" d="M475 442Q531 490 557 465Q595 509 712 488L770 457Q809 471 804 501Q787 546 749 556Q727 514 684 511Q600 557 542 527Q552 551 573 556Q496 565 475 442Z"/>
<path fill="#fffce0" d="M523 533L568 552L557 589Q534 576 523 533ZM757 541L786 525Q795 557 777 570Z"/>
<path fill="#fff78e" d="M120 112L129 149L170 165L131 174L123 219L108 172L67 160L111 152ZM858 50L873 101L927 118L870 128L857 181L845 126L791 113L844 104Z"/>
<path fill="#88f7cf" d="M73 142L30 115L36 93ZM135 89L145 46L159 62ZM908 74L927 31L950 48Z"/>
""",
}

for name, art in reactions.items():
    # Remove the resting mouth entirely when the expression owns the jaw.
    portrait = head
    if name != "ready":
        start = portrait.index('<path fill="#211123"')
        stop = portrait.index('<path fill="#fff4b3"',start)
        portrait = portrait[:start] + portrait[stop:]
    cut = portrait.index("<!-- Nose. -->")
    svg = ('<svg xmlns="http://www.w3.org/2000/svg" width="640" height="640" viewBox="4 -50 970 970">\n'
           '<!-- From the master cobie.svg via assets/source/ui/blue_hour/portraits.py -->\n'
           + defs + back + portrait[:cut] + art + portrait[cut:] + "</g></svg>\n")
    (TARGET / f"cobie_{name}.svg").write_text(svg)

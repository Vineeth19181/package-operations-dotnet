# Accessibility review plan — WCAG 2.1 AA / Section 508

Status: implementation and planned verification only. No conformance certification or formal accessibility training is claimed. The automated tests are included but have not been executed in this environment. Record actual observations in the table before submitting results.

| Criterion | Implementation | Manual check | Result |
|---|---|---|---|
| 1.3.1 Info and relationships | Labels, fieldset, table header scope and caption | JAWS forms and table navigation | Not run |
| 1.4.1 Use of color | Status and error conveyed as text | Inspect with color perception changes | Not run |
| 1.4.3 Contrast | Dark text, light surface, high-contrast buttons | Measure all text states with contrast analyzer | Not run |
| 1.4.10 Reflow | Responsive fields; data table has its own scroll region | 320 CSS px / 400% zoom; no page-level horizontal scrolling | Not run |
| 2.1.1 Keyboard | Native controls, focusable table scroll region | Tab, Shift+Tab, Enter, Space, arrow keys | Not run |
| 2.4.1 Bypass blocks | Skip link to main landmark | First Tab then Enter | Not run |
| 2.4.7 Focus visible | Custom visible outline | Inspect focus for every interactive element | Not run |
| 3.3.1/3.3.2 Errors and labels | Associated instructions, invalid state and focus on error | Enter invalid tracking ID and correct it | Not run |
| 4.1.2 Name, role, value | Semantic controls and labeled scroll region | JAWS announces names and states | Not run |
| 4.1.3 Status messages | Live status and alert regions | Search, empty result, error, pagination | Not run |

## JAWS workflow
Use Windows with JAWS and a supported browser. Record versions, date, exact steps, expected/actual speech, defects, and retest results. Navigate landmarks and headings; use Tab to reach the form; enter an invalid ID and check error announcement. Correct it, search, and listen to the result count. Use table navigation (Ctrl+Alt+Arrow keys) to verify meaningful headers. Verify paging, server failure, and zoom. Test the actual SSRS HTML report separately, including column/row relationships and report parameters. If PDF is distributed, test the exported PDF's tags, reading order and headings separately. Automated axe checks detect only a subset of requirements; a full review must cover all applicable criteria and Section 508 requirements.

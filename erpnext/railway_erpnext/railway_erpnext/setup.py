import os
from datetime import date

import frappe
from frappe.custom.doctype.custom_field.custom_field import create_custom_fields


def _complete_setup_wizard() -> None:
    system_settings = frappe.get_single("System Settings")
    if system_settings.setup_complete:
        return

    from frappe.desk.page.setup_wizard.setup_wizard import setup_complete

    current_year = date.today().year
    args = frappe._dict(
        language="English",
        lang="en",
        country=os.environ["ERPNEXT_COUNTRY"],
        timezone=os.environ["ERPNEXT_TIMEZONE"],
        currency=os.environ["ERPNEXT_CURRENCY"],
        email="Administrator",
        full_name="Administrator",
        company_name=os.environ["ERPNEXT_COMPANY"],
        company_abbr=os.environ["ERPNEXT_COMPANY_ABBR"],
        fy_start_date=f"{current_year}-01-01",
        fy_end_date=f"{current_year}-12-31",
        chart_of_accounts="Standard",
        domain="Services",
        enable_telemetry=0,
    )
    setup_complete(args)


def _ensure_custom_fields() -> None:
    create_custom_fields(
        {
            "Task": [
                {
                    "fieldname": "custom_external_task_id",
                    "label": "External Task ID",
                    "fieldtype": "Data",
                    "insert_after": "subject",
                    "unique": 1,
                    "read_only": 1,
                    "no_copy": 1,
                }
            ]
        },
        update=True,
    )


def _ensure_integration_user() -> None:
    email = os.environ["ERPNEXT_API_USER"]
    if frappe.db.exists("User", email):
        user = frappe.get_doc("User", email)
    else:
        user = frappe.get_doc(
            {
                "doctype": "User",
                "email": email,
                "first_name": "Telegram ERP",
                "enabled": 1,
                "send_welcome_email": 0,
                "user_type": "System User",
            }
        ).insert(ignore_permissions=True)

    existing_roles = {row.role for row in user.roles}
    for role in ("Projects User",):
        if role not in existing_roles:
            user.append("roles", {"role": role})

    user.api_key = os.environ["ERPNEXT_API_KEY"]
    user.api_secret = os.environ["ERPNEXT_API_SECRET"]
    user.save(ignore_permissions=True)


def _ensure_projects() -> None:
    company = os.environ["ERPNEXT_COMPANY"]
    for project_name in os.environ["ERPNEXT_PROJECTS"].split(","):
        project_name = project_name.strip()
        if not project_name or frappe.db.exists("Project", {"project_name": project_name}):
            continue
        frappe.get_doc(
            {
                "doctype": "Project",
                "project_name": project_name,
                "company": company,
                "status": "Open",
                "naming_series": "PROJ-.####",
                "percent_complete_method": "Task Completion",
            }
        ).insert(ignore_permissions=True)


def bootstrap() -> None:
    """Idempotently prepare ERPNext for the Convex integration."""
    _complete_setup_wizard()
    _ensure_custom_fields()
    _ensure_integration_user()
    _ensure_projects()
    frappe.db.commit()
    frappe.clear_cache()

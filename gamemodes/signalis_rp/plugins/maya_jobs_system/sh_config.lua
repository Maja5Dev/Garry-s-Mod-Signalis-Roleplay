
JI_HEAD = 1
JI_SENIOR = 2

JI_SENIOR_WORKER = 3
JI_REGULAR_WORKER = 4
JI_APPRENTICE = 5

SH_DEPARTMENTS = {
    electrical_department = {
        jobs = {
            energy_department_manager = {
                title = "Energy Department Manager",
                manager_of_department = true,
                importance = JI_HEAD,
            },
            master_electrician = {
                title = "Master Electrician",
                importance = JI_SENIOR_WORKER,
            },
            electrician = {
                title = "Electrician",
                importance = JI_REGULAR_WORKER,
            },
            apprentice_electrician = {
                title = "Apprentice Electrician",
                importance = JI_APPRENTICE,
            }
        }
    },

    food_department = {
        jobs = {
            food_department_manager = {
                title = "Food Department Manager",
                manager_of_department = true,
                importance = JI_HEAD,
            },
            chief_cook = {
                title = "Chief Cook",
                importance = JI_SENIOR_WORKER,
            },
            cook = {
                title = "Cook",
                importance = JI_REGULAR_WORKER,
            },
            food_worker = { -- a Botanist in facilities with a Hydroponics Department, see the food department plugin
                title = "Food Stocker",
                importance = JI_REGULAR_WORKER,
            },
        }
    },

    maintenance_department = {
        jobs = {
            head_of_maintenance_department = {
                title = "Head of Maintenance Department",
                title_short = "Head of MAD",
                manager_of_department = true,
                importance = JI_HEAD,
            },
            mechanic = {
                title = "Mechanic",
                importance = JI_REGULAR_WORKER,
            },
            janitor = {
                title = "Janitor",
                importance = JI_REGULAR_WORKER,
            },
        }
    },

    medical_department = {
        jobs = {
            head_of_medical_department = {
                title = "Head of Medical Department",
                title_short = "Head of MD",
                manager_of_department = true,
                importance = JI_HEAD,
            },
            senior_doctor = {
                title = "Senior Doctor",
                importance = JI_SENIOR_WORKER,
            },
            doctor = {
                title = "Doctor",
                importance = JI_REGULAR_WORKER,
            },
            apprentice_doctor = {
                title = "Apprentice Doctor",
                importance = JI_APPRENTICE,
            }
        }
    },

    internal_security_department = {
        jobs = {
            head_of_isd = {
                title = "Head of Internal Security Department",
                title_short = "Head of ISD",
                manager_of_department = true,
                importance = JI_HEAD,
            },
            senior_isd_officer = {
                title = "Senior ISD Officer",
                importance = JI_SENIOR_WORKER,
            },
            isd_officer = {
                title = "ISD Officer",
                importance = JI_REGULAR_WORKER,
            },
        }
    },

    external_threats_department = {
        jobs = {
            head_of_etd = {
                title = "Head of External Threats Department",
                title_short = "Head of ETD",
                manager_of_department = true,
                importance = JI_HEAD,
                redundand_to = "head_of_isd"
            },
            senior_etd_officer = {
                title = "Senior ETD Officer",
                importance = JI_SENIOR_WORKER,
            },
            etd_officer = {
                title = "ETD Officer",
                importance = JI_REGULAR_WORKER,
            },
        }
    },

    supply_department = {
        jobs = {
            head_of_supply_department = {
                title = "Head of Supply",
                manager_of_department = true,
                importance = JI_HEAD,
            },
            quartermaster = {
                title = "Quartermaster",
                importance = JI_REGULAR_WORKER,
            },
            supply_inspector = {
                title = "Supply Inspector",
                importance = JI_REGULAR_WORKER,
            },
        }
    },
}

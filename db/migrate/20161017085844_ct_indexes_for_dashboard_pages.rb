class CtIndexesForDashboardPages < ActiveRecord::Migration
  def up
    add_index "ct_groups", ["company_id"]
    add_index "ct_seats", ["company_id"]
    add_index "ct_shifts", ["company_id"]
    add_index "ct_task_types", ["company_id"]
    add_index "ct_tracking_rules", ["company_id"]

    add_index "ct_supervisor_assignments", ["shift_id", "group_id"]
    add_index "ct_supervisor_assignments", ["user_id"]
    add_index "ct_seat_assignments", ["shift_id", "group_id"]
    add_index "ct_seat_assignments", ["shift_id", "seat_id"]
    add_index "ct_operator_assignments", ["shift_id", "operator_id"]
    add_index "ct_operator_assignments", ["shift_id", "seat_id"]

    add_index "ct_tasks", ["group_id", "status", "closed_at", "start_no_earlier_than", "operator_id"], name: 'idx_tasks1'
  end

  def down
    remove_index "ct_groups", ["company_id"]
    remove_index "ct_seats", ["company_id"]
    remove_index "ct_shifts", ["company_id"]
    remove_index "ct_task_types", ["company_id"]
    remove_index "ct_tracking_rules", ["company_id"]

    remove_index "ct_supervisor_assignments", ["shift_id", "group_id"]
    remove_index "ct_supervisor_assignments", ["user_id"]
    remove_index "ct_seat_assignments", ["shift_id", "group_id"]
    remove_index "ct_seat_assignments", ["shift_id", "seat_id"]
    remove_index "ct_operator_assignments", ["shift_id", "operator_id"]
    remove_index "ct_operator_assignments", ["shift_id", "seat_id"]

    remove_index "ct_tasks", name: 'idx_tasks1'
  end
end

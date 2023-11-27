class AddPeriodicRunParametersToSavedReports < ActiveRecord::Migration
  def change
    add_column :saved_reports, :periodicity, :string, default: "none"
    add_column :saved_reports, :send_to, :string, default: "--- []\n"
  end
end

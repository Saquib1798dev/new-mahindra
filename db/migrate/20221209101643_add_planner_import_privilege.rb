class AddPlannerImportPrivilege < ActiveRecord::Migration
  def up
    unless CompanyPrivilege.where(name: "import_create_planner", description: "Can upload Create Planner", privilege_classification: "File Uploads").present?
      CompanyPrivilege.create!(name: "import_create_planner", description: "Can upload Create Planner", privilege_classification: "File Uploads")
    end
  end

  def down
    CompanyPrivilege.where(name: "import_create_planner", description: "Can upload Create Planner", privilege_classification: "File Uploads").delete_all
  end
end

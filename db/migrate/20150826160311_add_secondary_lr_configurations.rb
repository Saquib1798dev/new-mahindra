class AddSecondaryLrConfigurations < ActiveRecord::Migration
  def up
    add_column "provided_services", "outsourced", :boolean, default: false
    add_column "facilities", "printer", :string, default: "none"
  end

  def down
    remove_column "provided_services", "outsourced"
    remove_column "facilities", "printer"
  end
end

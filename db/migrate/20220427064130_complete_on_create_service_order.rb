class CompleteOnCreateServiceOrder < ActiveRecord::Migration
  def up
    add_column :provided_services, :complete_on_create,  :boolean  unless column_exists?(:provided_services, :complete_on_create)
  end

  def down
    remove_column :provided_services, :complete_on_create if column_exists?(:provided_services, :complete_on_create)
  end
end

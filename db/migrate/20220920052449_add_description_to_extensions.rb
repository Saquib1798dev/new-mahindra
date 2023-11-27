class AddDescriptionToExtensions < ActiveRecord::Migration
  def change
    add_column :extensions, :description, :string
  end
end

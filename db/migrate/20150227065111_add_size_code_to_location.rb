class AddSizeCodeToLocation < ActiveRecord::Migration
  def change
    add_column :locations, :size_code, :string, limit: 24
  end
end

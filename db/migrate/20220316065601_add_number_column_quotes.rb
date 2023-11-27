class AddNumberColumnQuotes < ActiveRecord::Migration
  def up
    unless column_exists?(:requests, :number)
      add_column :requests, :number, :string, :limit => "50"
    end
  end

  def down
    if column_exists?(:requests, :number)
      remove_column :requests, :number
    end
  end
end

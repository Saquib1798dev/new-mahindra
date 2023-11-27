class AddThemeColumnFacility < ActiveRecord::Migration
  def up
  	unless column_exists?(:facilities, :theme)
  		add_column(:facilities, :theme,:string,:length=> 32)
  	end
  end

  def down
	if column_exists?(:facilities, :theme)
  		remove_column(:facilities, :theme)
  	end
  end
end

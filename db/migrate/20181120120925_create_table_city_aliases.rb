class CreateTableCityAliases < ActiveRecord::Migration
  def up
  	unless table_exists?(:city_aliases)
  		create_table :city_aliases do |t|
  			t.column :city, :string, :limit=>50
  			t.column :alias, :string, :limit=>50
  			t.column :state, :string, :limit=>50
        t.timestamps
  		end
  	end
  end

  def down
  	if table_exists?(:city_aliases)
  		drop_table :city_aliases
  	end
  end
end

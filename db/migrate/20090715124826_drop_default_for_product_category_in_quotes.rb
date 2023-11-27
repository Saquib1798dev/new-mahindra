class DropDefaultForProductCategoryInQuotes < ActiveRecord::Migration
  def self.up
    # NOTE Following statement can't drop the default value, ie make it NULL
    # change_column_default(table_name, column_name, default)
    execute 'alter table quotes alter product_category drop default'
  end

  def self.down
  end
end

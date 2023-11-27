class AddCodAndTopayHoldInCategorycode < ActiveRecord::Migration
  def change
  	[["COD", "Hold"],
     ["To-Pay", "Hold"]].each { |name, category|
      if CategoryCode.where(name: name, category: category).count.zero?
        CategoryCode.create(name: name, category: category)
      end
    }
  end
end

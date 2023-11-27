class UpdateImportTranslationTypeForLabels < ActiveRecord::Migration
  def up
  	translations = ImportTranslationHeader.where(import_type: "Create Package Labels")
  	translations.update_all(import_type: "Assign Package Labels") if translations.present?
  end

  def down
  end
end

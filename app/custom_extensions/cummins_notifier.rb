class CumminsNotifier

  def update_division_on_ref(params)
    adl = params[:additonal_ref]
    lr = params[:additional_referenceable]
    return unless lr.is_a?(Lr)
    division = adl.try(:data).try(:[], "division").presence || adl.try(:data).try(:[], "Division")
    Lr.transaction do
      if division.present? && lr.ref2 != division
        lr.ref2 = division
        lr.save
      end
    end
  end
end

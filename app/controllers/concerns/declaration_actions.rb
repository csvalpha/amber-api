# Member actions of declarations, shared by the v1 and v2 API.
# The including controller defines set_model and render_model_errors(model).
module DeclarationActions
  extend ActiveSupport::Concern

  included do
    before_action :set_model, only: %i[approve reject mark_manually_paid book receipt pdf]
  end

  # The decision is taken under a row lock (with_lock reloads the record), so two concurrent
  # decisions cannot both pass the pending check in the policy
  def approve
    approved = @model.with_lock do
      authorize @model
      @model.approve!(current_user)
    end
    return render_model_errors(@model) unless approved

    DeclarationMailer.approved_email(@model).deliver_later
    head :no_content
  end

  def reject
    rejected = @model.with_lock do
      authorize @model
      @model.reject!(params[:rejection_reason])
    end
    return render_model_errors(@model) unless rejected

    DeclarationMailer.rejected_email(@model).deliver_later
    head :no_content
  end

  # Locked like approve, so it can not race a second manual payment
  def mark_manually_paid
    paid = @model.with_lock do
      authorize @model
      @model.mark_manually_paid!(current_user)
    end
    return render_model_errors(@model) unless paid

    head :no_content
  end

  def book
    booked = @model.with_lock do
      authorize @model
      @model.book!(params[:booking_number], current_user)
    end
    return render_model_errors(@model) unless booked

    head :no_content
  end

  def receipt
    authorize @model
    return head :not_found if @model.receipt.blank?

    send_file @model.receipt.path, type: @model.receipt.content_type, disposition: 'inline'
  end

  def pdf
    authorize @model

    pdf = DeclarationPdf.new(@model)
    send_data pdf.render, filename: pdf.filename, type: 'application/pdf'
  end
end

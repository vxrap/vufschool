class Api::Admin::NotesController < Api::Admin::BaseController
  def create
    lead = Lead.find(params[:lead_id])
    lead.add_note!(params.require(:body), by: current_user)
    render json: { lead: AdminJson.lead(lead.reload, events: true) }, status: :created
  end
end

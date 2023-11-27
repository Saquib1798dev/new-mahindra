class SupplementaryServicesManage extends React.Component {
  constructor(props) {
    super(props);
    
        
    this.state = {
       
      requests: {services_req : { url: "/uiapi/manage_supplementary_services/".concat(this.props.company_id) } },
      tab: "services",
      view: "list",
       showToast:false,
      toastMessage: ' ',
      


    }
  }

  
  handleToastMessage(messageValue){
   
    this.setState({showToast:true, toastMessage:messageValue});
   
    
  }
  onCloseToast(e){
   
    this.setState({showToast:false, toastMessage:''});
  }

  onServiceItemsTabClicked(selectedRow,action)
  {
    this.setState({
      tab: "service_items",
      selectedService: selectedRow
    });

  }

  onBackButtonClick(e)
  {
    this.setState(
      {tab: "services"}
    );
  }
  
  render(){
    return (
      <AuthProvider>
        <IfAuthorized privileges="manage_supplementary_services" displayForNotAuthorized={DisplayForNotAuthorizedFullWidth}>
        <React.Fragment>
        {
          (this.state.tab == "services" )? (
          <FetchAndRender requests={this.state.requests} >
            {({responses, requestHadError}) => (
              <React.Fragment>
                {requestHadError ? ( 
                  <div> 
                  {
                  		Object.keys(responses).map(k => (
                  		responses[k].error? (<div key={k}>{JSON.stringify(responses[k].error)}</div>) : null
                 		))
                  } 
                  </div>
                ) : (
                  <div>
                  {(this.state.showToast) ? (<SXToast message={this.state.toastMessage} show={this.state.showToast} onCloseToast={(e)=>this.onCloseToast(e)}/>): null}
                   
                   <SupplementaryServicesConfig previous_page={this.props.previous_page}
                    onToastMessageChange={(messageValue)=>this.handleToastMessage(messageValue)}
                    company_id={this.props.company_id}
                    is_shipx_customer={this.props.shipx_customer}
                    is_vendor={this.props.is_vendor} is_customer={this.props.is_customer} 
                    service_provider_id={this.props.service_provider_id}
                    display_name={this.props.display_name} 
                    partner_id = {this.props.partner_id}
                    onServiceItemClicked={(selectedRow, action)=>this.onServiceItemsTabClicked(selectedRow, action)}/> 
   
                  </div>
                )}
              </React.Fragment>
            )}
          </FetchAndRender> ) : (null)
        }
        {
          (this.state.tab == "service_items")? (
            <div>
             <SupplementaryServiceItemsConfig onToastMessageChange={(messageValue)=>this.handleToastMessage(messageValue)} selectedService={this.state.selectedService} company_id={this.props.company_id} onBackButtonClick={(e)=>this.onBackButtonClick(e)}/>
            </div>
            ) : null
        }
          
          </React.Fragment>
        </IfAuthorized> 
      </AuthProvider>
    );
  }
}

const ServicesInfo = (props) => {
   
      return (<div><h4>Supplementary services for {props.display_name} &nbsp;
    {(props.showBackButton) ? (<i className="fa fa-reply tipsy_tag" title="Back" onClick={(e) =>  props.onBackButtonPressed(e)} style={{"color": "blue", "cursor": "pointer"}}/>) : null} </h4></div>);

}


class SupplementaryServiceItemsConfig extends React.Component{
	constructor(props){
		super(props);
		
		this.state ={
			provided_service_id: this.props.selectedService.id,
			company_id: this.props.company_id,
			requests: {service_items_request : { url: "/uiapi/supplementary_service_items?provided_service_id=".concat(this.props.selectedService.id.toString()).concat("&company_id=").concat(this.props.company_id.toString()) }},
			
			view: "list",
			serviceItemTableVars: [{table_header: "Name", api_field:"display_name"}, 
                         {table_header: "Unit", api_field:"unit_type"},
                         {table_header: "Enabled?", api_field:"active", bool: true},
                        {table_header: "Actions" }
                         ],
      showToast:false,
      toastMessage: ' ',
      showAlert: true

		}
	}
	handleToastMessage(messageValue){

    
  	this.setState({showToast:true, toastMessage:messageValue});
   
 	 }

  	onCloseToast(e){
   
    	this.setState({showToast:false, toastMessage:''});
  	}

	onAddServiceItemButtonClick(e) {
    	e.preventDefault();
    	this.setState({view: "create"});
  	}
  	onBackButtonPressed(e)
  	{
  		e.preventDefault();
  		this.setState(
  			{
  				view: "list",
  				showAlert: false
  			});
  	}

  	onActionButtonClick(selectedServiceItem, action){

  		event.preventDefault();
        this.setState(
        {
          view: action,
          selectedServiceItem: selectedServiceItem,
          showAlert: true,
       });

  	}


  onAlertDismiss(e){
    this.setState({showAlert: false, view: "list"});
  }

	render(){
		
    const DeletePermissions = "manage_supplementary_services";
    const ManagePersmissions = "manage_supplementary_services";
		return(
			<React.Fragment>
        		{
        			this.state.view == "list" ? (
          			<FetchAndRender requests={this.state.requests} >
            			{({responses, requestHadError}) => (
              				<React.Fragment>
                			{	requestHadError ? (
                 				 <div> 
                 				 	<p>{responses.service_items_request.error.exception.message}</p>
                 				 </div> 
                				) : 
                				(
                 					<div>
                 					{(this.state.showToast) ? (<SXToast message={this.state.toastMessage} show={this.state.showToast} onCloseToast={(e)=>this.onCloseToast(e)}/>): null}
                 						<ServiceItemsInfo selectedService={this.props.selectedService} onBackButtonPressed={(e)=>this.props.onBackButtonClick(e)}/>
                 						<AddServiceItemButton onClick = {(e) => this.onAddServiceItemButtonClick(e)} />
                    					<div>
                      						<ServiceItemsTable deletePermissions={DeletePermissions} managePermissions={ManagePersmissions} tableVars = {this.state.serviceItemTableVars} serviceItems = {responses.service_items_request.response} onActionButtonClick ={(selectedServiceItem, action) =>this.onActionButtonClick(selectedServiceItem, action)} /> 
                   			 			</div>
                   			 		</div>

                				)
                			}
              				</React.Fragment>

            			)}
          			</FetchAndRender>
        			) : null 
        		}
        		{
          			this.state.view == "edit" ? ( 
            			<SupplementaryServiceItemForm 
                  provided_service_name={this.props.selectedService.name}
                   id = {this.state.selectedServiceItem.id} 
                   selectedServiceItem= {this.state.selectedServiceItem} 
                   company_id={this.props.company_id} view={this.state.view} 
                   handleToastMessage={(message)=>this.handleToastMessage(message)}
                   onBackButtonPressed={(e)=>this.onBackButtonPressed(e)}/> )
            		 : (null)
        		}
        		{
          			this.state.view == "create"?
          			(<SupplementaryServiceItemForm 
                  provided_service_id = {this.props.selectedService.id} 
                  provided_service_name={this.props.selectedService.name} 
                  company_id={this.props.company_id} view={this.state.view} 
                  handleToastMessage={(message)=>this.handleToastMessage(message)}
                  onBackButtonPressed={(e)=>this.onBackButtonPressed(e)}/> )
          			:null
        		}
            
        
        
     		 </React.Fragment>
		);
	}
}

const AddServiceItemButton = (props) => {
  var Button = ReactBootstrap.Button;
  var Glyphicon = ReactBootstrap.Glyphicon;
  return (
    <div className="mt-2">
    <span className="button"><button onClick={(e) => props.onClick(e)}>New Service Item</button></span>
    </div>);
 
}

const ServiceItemsTable = (props) => {
   return (
    <React.Fragment>
      <SXTable hover>
        <ServiceItemsTableHeader tableVars = {props.tableVars} />
        <ServiceItemsTableRows deletePermissions={props.deletePermissions} managePermissions={props.managePermissions} tableVars = {props.tableVars} serviceItems = {props.serviceItems} onActionButtonClick={(selectedServiceItem, action)=>props.onActionButtonClick(selectedServiceItem, action)}/>
      </SXTable>
    </React.Fragment>
  );
}

const ServiceItemsTableHeader = (props) => {
  return (
    <thead>
      <tr>
        {props.tableVars.map((tableVar) => (<th key={tableVar.table_header} >{tableVar.table_header}</th>))}
      </tr>
    </thead>
  );
}

const ServiceItemsTableRows = (props) => {
  return <tbody>{props.serviceItems.map(serviceItemObj => (<ServiceItemsTableRow deletePermissions={props.deletePermissions} managePermissions={props.managePermissions} key={serviceItemObj.service_item.id} serviceItem={serviceItemObj.service_item} tableVars = {props.tableVars} id ={serviceItemObj.service_item.id} onActionButtonClick={(selectedServiceItem, action)=>props.onActionButtonClick(selectedServiceItem, action)} />))}</tbody>;
}

const ServiceItemsTableRow = (props) => {
   return (
    <tr>
      {props.tableVars.map(
        tableVar => (
          <td key={tableVar.table_header}>
            {
              tableVar.bool ? ( props.serviceItem[tableVar.api_field]? (<i className="fa fa-check tipsy_tag" style={{"color": "green"}}></i>):null) :
                (tableVar.table_header == "Actions"? 
                  (<AddActionButtons deletePermissions={props.deletePermissions} managePermissions={props.managePermissions} showDeleteButton={false} showEditButton={true} selectedRow= {props.serviceItem} id ={props.id} onActionButtonClick={(selectedRow, action)=>props.onActionButtonClick(selectedRow, action)}/>) 
                    :(props.serviceItem[tableVar.api_field])
            
            )
              
          }
          </td>
        )
      )}
    </tr>
  );
}

const ServiceItemsInfo = (props) =>{
return (
  <div className="h4">
    Supplementary Service Items for {props.selectedService.name} &nbsp;
    <i className="fa fa-reply tipsy_tag" title="Back" onClick={(e) =>  props.onBackButtonPressed(e)} style={{"color": "blue", "cursor": "pointer"}}/>
  </div>
 );

}
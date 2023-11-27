class Zones extends React.Component{
	constructor(props){
		super(props);
		this.state = { 
			requests:{zone_request:{url: "/uiapi/zones?facility_id=".concat(this.props.facility_id.toString())}},
			view: "list",
			zoneTableVars: [{table_header: "Zone", api_field: "zone"}, {table_header: "Actions", actions: true}],
      		create_request:  {url: "/uiapi/zones", method:"POST" , body: null, id: "location_create_request"}

		};
	}

	onZoneButtonClick(e){
		e.preventDefault();
		this.setState({view: "add"});
	}

  createZone(data) {
    request = this.state.create_request;
    request.body = {zone: data};
    fetchData = new FetchData(request);
    this.setState({isFetching:true})
    fetchData.execute()
      .then(response => {
        return response.json().then(res => ({ body: res, id: response.id, ok: response.ok }))
       })
       .then(response => {
         if(response.ok) {
          // We need to have a success alert here 
          // and change state
          this.setState({isFetching: false, view: "list"});
         } else {
          // handle error here
         }
       })
       .catch(error => {
         console.log(error);
       });
  }


	render(){
		console.log("Zones: in render method");
		return (
      <React.Fragment>
        { this.state.view == "list" ? (
			    <FetchAndRender requests={this.state.requests}>
			      {({responses, requestHadError}) => ( 
				      <React.Fragment>
				        { requestHadError ?  (
						      <div>
							      <p>Hello, some error</p> 
						      </div>
					      ): (
						      <div>
									  <AddZoneButton onClick = {(e) => this.onZoneButtonClick(e)}/>
									  <ZoneTable tableVars = {this.state.zoneTableVars} zones={responses.zone_request.response}/>
                  </div>
                ) }
              </React.Fragment>
            )}
          </FetchAndRender>
        ) : null }
				{ 
					this.state.view == "add" ?(<ZoneForm facility_id={this.props.facility_id} onFormSubmit= {(data) => this.createZone(data)}/> ): null
				}
			</React.Fragment>
		);
	}
}

Zones.propTypes ={
	facility_id : PropTypes.number.isRequired
}

const AddZoneButton = (props) =>{
	return (<a className="button" href="#" onClick ={(e) => props.onClick(e)}><span>Add Zone</span></a>);
}
const AddActionButton =(props )=>  {
	
	return (<div className="actions"><i className="far fa-trash-alt mx-1" title="Delete" alt="Delete"></i></div>);
	
}
const ZoneTable = (props) => {
	return(
		<React.Fragment>
			<table className="table">
				<tbody>
					<ZoneTableHeader tableVars = {props.tableVars} />
					<ZoneTableRows tableVars={props.tableVars} zones ={props.zones}/>
				</tbody>
			</table>
		</React.Fragment>
		);
}

const ZoneTableHeader = (props) => {

	return(
	<tr>
	{props.tableVars.map(tvar => (<th key={tvar.table_header}> {tvar.table_header} </th>))}
	</tr>
	);
}
const ZoneTableRows = (props) => {
  return (props.zones.map(zoneObj => (<ZoneTableRow key={zoneObj.zone.id} zone={zoneObj.zone} tableVars = {props.tableVars} />)));
}

const ZoneTableRow = (props) => {
  return (
    <tr>
      {props.tableVars.map(
        tableVar => (
          <td key={tableVar.table_header}>
            {tableVar.table_header == "Actions" ? (
               <AddActionButton/> ) : ( props.zone[tableVar.api_field])
        	}
          </td>
        )
      )}
    </tr>
  );
}

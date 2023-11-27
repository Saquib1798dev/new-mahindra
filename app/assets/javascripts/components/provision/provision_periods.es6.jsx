class ProvisionPeriods extends React.Component{
  constructor(props)
  {
    super(props);
    this.state = {
      active_provision_periods: this.props.active_provision_periods,
      closed_provision_periods:[],
      request: {url: window.location.href.replace(/(\/(provision_periods)|$).*/, "/provision_periods/all_provision_details"), method:"GET", body: null, id: "u"}
    }
  }
  
  handleDownload(status){
    request = window.location.href.replace(/(\/(provision_periods)|$).*/, "/provision_periods/" + event.target.id + "/all_provision_details?status=" + status )
    javascript:location.href = request;
  }

  handleClosedProvisions(){
    request = this.state.request
    params = {period_type: 'closed'};
    params = HashtoParams(params)
    request.url = request.url.replace(/(provision_periods).*/,"provision_periods?").concat(params)
    fetchData = new FetchData(request);
    fetchData.execute()
    .then(response => {
      return response.json().then(res => ({ body: res, id: response.id, ok: response.ok }))
    })
    .then(response => {
     if(response.ok) {
      this.setState({closed_provision_periods: response.body.closed_provision_periods})
     }
     else {
      javascript:location.href = window.location.href;
     }
    })
    .catch(error => {
     console.log(error);
    });
  }

  render(){
    handleDownload = this.handleDownload.bind(this)
    if( this.props.active_provision_periods.length == 0){
      var active_list = <tr><td colSpan='4'><center>No Active records</center></td></tr>
    }else{
      var active_list = $.map( this.props.active_provision_periods, function(provision, index) {
        return (
          <tr key={index}>
            <td>{provision.period}</td>
            <td>{provision.status}</td>
            <td>{provision.revenue_size}</td>
            <td>{provision.cost_size}</td>
            <td>
              {
                provision.failed_size == 0 ? provision.failed_size : 
                (<a href="#" style={{ color: '#B4593D' }} onClick={handleDownload.bind(this, "failed")} id={provision.id} value={"failed"}>
                {provision.failed_size} </a>)
              }
            </td>
            <td>
              <a href="#" className="fa fa-tasks" title="All Provisions" style={{"color": "#007bff"}} onClick={handleDownload.bind(this, "all")} id={provision.id}/>
            </td>
          </tr>
        )
      })
    }
    return(
      <React.Fragment>
        <div className="card">
          <div className="card-header" style={{"backgroundColor": "white"}}>
            <a className="collapsed d-block pull-right" data-toggle="collapse" href="#collapse-active_period" aria-expanded="true" aria-controls="collapse-collapsed" id="heading-active_period"><i className="fa fa-chevron-down tipsy_tag" title = 'Show Active Periods'></i></a>
            <h6 style={{"marginBottom": "0rem"}}><b>Active Periods</b></h6>
          </div>
          <div id="collapse-active_period" className="collapse show" aria-labelledby="heading-active_period">
            <div className="card-body">
              <table className="data zebra ">
                <thead>
                  <tr>
                    <th>Provision Period </th>
                    <th>Status</th>
                    <th>Revenue Count</th>
                    <th>Cost Count</th>
                    <th>Failed Provisions Count</th>
                    <th>Actions</th>
                  </tr>
                </thead>
                <tbody>
                  {active_list}
                </tbody>
              </table>
            </div>
          </div>
        </div><br/>
        <ClosedList handleClosedProvisions={this.handleClosedProvisions.bind(this)} closed_provision_periods={this.state.closed_provision_periods} />
      </React.Fragment>
    );
  }
}

class ClosedList extends React.Component{ 
  render(){
  if( this.props.closed_provision_periods.length == 0){
      var closed_list = <tr><td colSpan='4'><center>No Active records</center></td></tr>
    }else{
      var closed_list = $.map( this.props.closed_provision_periods, function(provision, index) {
        return (
          <tr key={index}>
            <td>{provision.period}</td>
            <td>{provision.status}</td>
            <td>{provision.details_size}</td>
            <td>
              {
              provision.failed_size
              }
            </td>
            <td>{provision.total_revenue}</td>
            <td>{provision.total_cost}</td>
          </tr>
        )
      })
    }

  return (
    <div className="card">
      <div className="card-header" style={{"backgroundColor": "white"}} onClick={this.props.handleClosedProvisions}>
        <a className="collapsed d-block pull-right" data-toggle="collapse" href="#collapse-closed_period" aria-expanded="true" aria-controls="collapse-collapsed" id="heading-closed_period"><i className="fa fa-chevron-down tipsy_tag" title = 'Show Active Periods'></i></a>
        <h6 style={{"marginBottom": "0rem"}}><b>Closed Periods</b></h6>
      </div>
      <div id="collapse-closed_period" className="collapse" aria-labelledby="heading-closed_period" >
        <div className="card-body">
          <table className="data zebra ">
            <thead>
              <tr>
                <th>Provision Period </th>
                <th>Status</th>
                <th>Shipments Count</th>
                <th>Failed Jobs Count</th>
                <th>Total Revenue</th>
                <th>Total Cost</th>
              </tr>
            </thead>
            <tbody>
              {closed_list}
            </tbody>
          </table>
        </div>
      </div>
    </div>
  );
  }
}
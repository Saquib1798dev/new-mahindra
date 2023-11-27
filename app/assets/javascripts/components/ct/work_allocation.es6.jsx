class CtWorkAllocaton extends React.Component {

  constructor(props) {
    super(props);
    this.state = {};
    this.state.update_request = {url: "/uiapi/ct/rosterings/work_allocation_submit", method:"POST", body: null, id: "work_allocation_submit"};
    this.state.filterText = "";
    this.state.request = {url: window.location.href, method:"GET", body: null, id: "work_allocation"};
    this.state.shift_id = this.props.shift_id
    this.state.group_id = this.props.group_id;
    this.state.customer_id = this.props.customer_id;
    this.state.vendor_id = this.props.vendor_id;
    this.state.customers = this.props.customers;
    this.state.shifts = this.props.shifts;
    this.state.groups = this.props.groups;
    this.state.vendors = this.props.vendors;
    this.state.operators = this.props.operators;
    this.state.all_operators = this.props.all_operators;
    this.state.operator = this.props.operator;
    this.state.from_operator = this.props.from_operator;
    this.state.action = this.props.action;
    this.state.limit = 50;
    this.state.location_id = "";
    this.state.locations = [];
    this.state.task_list = [];
    this.state.loading = true;
    this.state.criteria_need = true;
    this.state.fetch_tasks_path = {url: window.location.href.replace(/(ct).*/, "ct/fetch_tasks_for_work_allocation?"), 
                                  method:"GET", body: null, id: "fetch_tasks"};
  }
  componentWillMount(){
    if( window.location.href.includes("reallocation") && (this.state.from_operator == null)){
      this.setState({loading: false, task_list: []})
    }else{
      request = this.state.fetch_tasks_path;
      params = {group_id: this.state.group_id, shift_id: this.state.shift_id, vendor: this.state.vendor_id, customer: this.state.customer_id, from_operator: this.state.from_operator, 
                limit: this.state.limit, criteria_need: this.state.criteria_need, location_id: this.state.location_id };
      params = HashtoParams(params)
      request.url = request.url.replace(/(fetch_tasks_for_work_allocation).*/,"fetch_tasks_for_work_allocation?").concat(params)
      fetchData = new FetchData(request);
      this.setState({task_list: [],loading: true})
      fetchData.execute()
      .then(response => {
        return response.json().then(res => ({ body: res, id: response.id, ok: response.ok }))
       })
       .then(response => {
         if(response.ok) {
          $("#select_all").prop("checked", false)
          if(this.state.criteria_need == true){
            this.setState({task_list: response.body.task_list, loading: false, vendors: response.body.vendors, locations: response.body.locations })
          }
          else{
            this.setState({task_list: response.body.task_list, loading: false})
          }
         } 
         else {
          javascript:location.href = window.location.href;
         }
       })
       .catch(error => {
         console.log(error);
       });
     }
  }
  handleGroupSelect(id){  
    request = this.state.request;
    if(id.id == "group_id"){
      params = {group_id: id.value, from_react: true}
      this.setState({criteria_need: true})
    }
    else if(id.id == "shift_id")
    {
      params = {group_id: this.state.group_id, customer_id: this.state.customer_id, vendor_id: this.state.vendor_id, shift_id: id.value, from_react: true}
      this.setState({criteria_need: false})
    }
    else
    {
      var x = ["shift_id", "group_id", "customer_id", "vendor_id",  "from_operator"]
      var a =[]
      for (var i = 0, l = x.length; i < l; i++) {
        if (x[i] == id.id) {
          a.push(id.value);
        }
        else
        {
          a.push(this.state[x[i]])
        }
      }
      params = {shift_id: a[0], group_id: a[1], customer_id: a[2], vendor_id: a[3], from_operator: a[4], from_react: true}
      this.setState({criteria_need: false})
    }
    params = HashtoParams(params)
    request.url = request.url.replace(/(allocation).*/, "allocation?").concat(params)
    fetchData = new FetchData(request);
    this.setState({loading: true})
    fetchData.execute()
    .then(response => {
      return response.json().then(res => ({ body: res, id: response.id, ok: response.ok }))
     })
     .then(response => {
       if(response.ok) {
        $("#select_all").prop("checked", false);
        this.setState({shift_id: response.body.shift_id, group_id: response.body.group_id, vendor_id: response.body.vendor_id, customer_id: response.body.customer_id,
            operator: response.body.operator, operators: response.body.operators, customers: response.body.customers,
            from_operator: response.body.from_operator, all_operators: response.body.all_operators}, () => {this.componentWillMount();});   
        
       } 
     })
     .catch(error => {
       console.log(error);
     });
  };
  handleOperatorSelect(operator){
    $("#operator_id").val(operator.value);
    $("#operator_id2").val(operator.value);
    this.setState({operator: operator.value})
  }
  handleSubmit(){  
    request = this.state.update_request;
    task_lists = this.state.task_list.filter(function(product) {
      if(product.is_checked == true){ 
        return product;
      }
    });
    operator_id = $("#operator_id").val()
    if(operator_id == null){
      alertify.error("Operator Must be Selected")
    }else if(task_lists.length == 0){
      alertify.error("Task Must be Selected")
    }else{
      request.body= {rostering: {task_list: {task_lists}, operator_id: operator_id, shift_id: this.state.shift_id, group_id: this.state.group_id}};
      fetchData = new FetchData(request);
      this.setState({loading:true})
      fetchData.execute()
      .then(response => {
        return response.json().then(res => ({ body: res, id: response.id, ok: response.ok }))
       })
       .then(response => {
         if(response.ok) {
          $("#select_all").prop("checked", false)
           alertify.success(response.body.message);
          this.componentWillMount();
         } else {
          javascript:location.href = window.location.href;
         }
       })
       .catch(error => {
         console.log(error);
       });
     }
  }
  handleLocationSelect(val){
    this.setState({criteria_need: false, location_id: val.value}, () => {this.componentWillMount();}) 
  }
  handleTransporterSelect(val){
    this.setState({criteria_need: false, vendor_id: val.value}, () => {this.componentWillMount();}) 
  }
  handleSelectAll(){
    if(event.target.checked){
      tasks = this.state.task_list.map(function(task){ task.is_checked = true; return task; })
      this.setState({task_list: tasks})
    }else{
      tasks = this.state.task_list.map(function(task){ task.is_checked = false; return task; })
      this.setState({task_list: tasks})
    }
  }
  handleCheckChieldElement(row){
    if (event.target.checked){
      row.is_checked =true
    }else{
      row.is_checked = false
    }
  }
  handleClick(count){
    a = [50, 100, 250, 500]
    a.forEach(function(s) {
    if(count != s){ 
      $("#"+s.toString()).prop("checked", false)
    }else{
      $("#"+s.toString()).prop("checked", true)
    }})
    this.setState({limit: count, criteria_need: false}, () => {this.componentWillMount();}) 
  }
  handleBack(){
    if( window.location.href.includes("account_manager")){
      javascript:location.href =  window.location.href.replace(/(account_manager_work_).*/,"ct_account_manager_dashboard");
    } else{
      javascript:location.href =  window.location.href.replace(/(_work).*/,"_dashboard_v2");
    }
  }

  render() {
    from_operator = this.state.from_operator
    operators = this.state.operators
    all_operators = (window.location.href.includes("reallocation")) ? this.state.all_operators.filter(function(op){ if(op.value !== from_operator ){return op}}) : this.state.all_operators
    return (
      <div className="">
        <FormTable group_id={this.state.group_id} groups={this.state.groups} shift_id={this.state.shift_id} shifts={this.state.shifts} from_operator={from_operator}
        operators={this.state.all_operators} customer_id={this.state.customer_id} customers={this.state.customers} vendor_id={this.state.vendor_id} vendors={this.state.vendors} 
        handleGroupSelect={this.handleGroupSelect.bind(this)} handleLocationSelect={this.handleLocationSelect.bind(this)} locations={this.state.locations}
        handleBack={this.handleBack.bind(this)} handleTransporterSelect={this.handleTransporterSelect.bind(this)}/>
        <br/>
        <span>Rows: &nbsp;50:<input id="50" type="checkbox" defaultChecked={this.state.limit == 50} onClick={this.handleClick.bind(this, 50)}/>&nbsp;&nbsp;&nbsp;100:
          <input id="100" type="checkbox" defaultChecked={this.state.limit == 100} onClick={this.handleClick.bind(this, 100)}/> &nbsp;&nbsp;&nbsp;250:
          <input id="250" type="checkbox" defaultChecked={this.state.limit == 250} onClick={this.handleClick.bind(this, 250)}/> 
            &nbsp;&nbsp;&nbsp;500:<input id="500" defaultChecked={this.state.limit == 500} type="checkbox" onClick={this.handleClick.bind(this, 500)}/>
        </span>   
        <span className="right"> <Chosen id="operator_id" defaultVal={this.state.operator} type="operators" items={all_operators} label={<b>Operator: </b>} width="180px" 
                  onChange={this.handleOperatorSelect.bind(this)} /> &nbsp;
          <SXButton submitName={(window.location.href.includes("reallocation")) ? "Re-Allocate" : "Allocate"} onClick={this.handleSubmit.bind(this)} />
        </span>     
        <TaskTable className="data zebra" operators={this.state.task_list} loading={this.state.loading}
            handleCheckChieldElement={this.handleCheckChieldElement.bind(this)} handleSelectAll={this.handleSelectAll.bind(this)}/>
        <div className="right">
        <span >
          <Chosen id="operator_id2" defaultVal={this.state.operator} type="operators" items={all_operators} label={<b>Operator: </b>} width="180px" 
                  onChange={this.handleOperatorSelect.bind(this)} /> &nbsp;
          <SXButton submitName={(window.location.href.includes("reallocation")) ? "Re-Allocate" : "Allocate"} onClick={this.handleSubmit.bind(this)} />
        </span>
        </div>
      </div>
    );
  }
}

class FormTable extends React.Component {
  render() {
    $("#customer_id").val(this.props.customer_id);
    return(
    <div> 
    <span>
    <h2 className="left">{(window.location.href.includes("reallocation")) ? "Work Re-Allocation" : "Work Allocation"} </h2>
      <a href="#" style={{ color: '#B4593D'}} className="right" onClick={this.props.handleBack.bind(this)}>« Back to Dashboard</a> </span>
    <form className="full_width ">
      <table className="invisible_table" style={{"width": '100%'}}>
      <tbody>
      <tr><td>
        <Chosen id="group_id" defaultVal={this.props.group_id} type="groups" items={this.props.groups} label={<b>Group: &emsp;&nbsp;&nbsp;</b>} width="150px"
                  onChange={this.props.handleGroupSelect.bind(this)}/></td>
        <td><Chosen id="shift_id" defaultVal={this.props.shift_id} type="shifts" items={this.props.shifts} label={<b>Shift: </b>} width="150px"
                  onChange={this.props.handleGroupSelect.bind(this)}/></td>
        <td><Chosen id="location_id" type="locations" items={this.props.locations} label={<b>Location: </b>} width="180px" 
                  onChange={this.props.handleLocationSelect.bind(this)}/></td> 
      </tr>
      <tr><td>&nbsp;</td><td></td><td></td></tr>
      <tr>
        <td><Chosen id="customer_id" defaultVal={this.props.customer_id} type="customers" items={this.props.customers} label={<b>Customer: </b>} width="150px"
                  onChange={this.props.handleGroupSelect.bind(this)}/></td>
        <td><Chosen id="vendor_id" defaultVal={this.props.vendor_id} type="vendors" items={this.props.vendors} label={<b>BA: &nbsp;&nbsp; </b>} width="150px"
                  onChange={this.props.handleTransporterSelect.bind(this)}/></td>
      {(window.location.href.includes("reallocation")) ? (<td>
        <Chosen id="from_operator" type="operators" items={this.props.operators} defaultVal={this.props.from_operator} label={<b>From: &emsp;&nbsp;&nbsp;</b>} width="180px"
                  onChange={this.props.handleGroupSelect.bind(this)}/></td>) : <td></td>}
      </tr>
      </tbody>
      </table><br/> 
    </form>
    </div>
    );
  }
}
class TaskTable extends React.Component {
  render() {
    var Spinner = ReactBootstrap.Spinner;
    var Table   = ReactBootstrap.Table;
     handleCheckChieldElement = this.props.handleCheckChieldElement;

    var product = this.props.loading ? (
          <React.Fragment><tr><td></td><td></td><td></td><td></td><td>
           &nbsp;<Spinner animation="border" /></td>
            <td></td><td></td><td></td><td></td></tr>
          </React.Fragment>
        ) : ((this.props.operators.length == 0) ? 
        (<tr><td colSpan='10'><center>No Data Found</center></td></tr>) : 
        this.props.operators.map(function(product, index) {
          if (product.id.toString().indexOf("") === -1) {
            return;
          }
          return (<TaskRow product={product} key={product.id} handleCheckChieldElement={handleCheckChieldElement}/>)
        }))
  
    return (
       <Table striped hover size="sm" className={this.props.className}>
          <thead>
            <tr>
              <th><input id="select_all" type="checkbox" onClick={(e)=> this.props.handleSelectAll(this)}/></th>
              <th>Task Date</th>
              <th>Vehicle</th>
              <th>Lr/Trip #</th>
              <th>Sub Task Count</th>
              <th>Dispatch Date</th>
              <th>Location</th>
              <th>Customer</th>
              <th>BA</th>
              <th>ETA</th>
            </tr>
          </thead>
          <tbody>
            {product}
          </tbody>
        </Table>
    );
  }

}

class TaskRow extends React.Component {
  render() {
    return (
      <tr>
        <td>
          <input type="checkbox" id={this.props.product} onClick={(e)=> this.props.handleCheckChieldElement(this.props.product)} defaultChecked={this.props.product.is_checked}/>
        </td>
        <td>
          {this.props.product.task_date}
        </td>
        <td>
         {this.props.product.vehicle}
        </td>
        <td>
          {this.props.product.trailer}
        </td>
        <td>
          {this.props.product.sub_task_count}
        </td>
        <td>
          {this.props.product.dispatch_date}
        </td>
        <td>
          {this.props.product.location}
        </td>
        <td>
          {this.props.product.customer}
        </td>
        <td>
          {this.props.product.transporter}
        </td>
        <td>
          {this.props.product.eta}
        </td>
      </tr>
    );
  }
}
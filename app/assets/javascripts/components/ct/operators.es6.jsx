class OperatorAssignment extends React.Component {

  constructor(props) {
    super(props);
    this.state = {};
    this.state.update_request = {url: window.location.href.replace(/(assignment_form).*/, "save_assignment"), method:"POST", body: null, id: "save_assignment"};
    this.state.filterText = "";
    this.state.request = {url: window.location.href, method:"GET", body: null, id: "assignment_form"};
    this.state.group_id = this.props.group_id,
    this.state.account_manager = this.props.account_manager;
    this.state.operators = this.props.operators;
    this.state.available_operators = this.props.available_operators;
    this.state.groups = this.props.groups;
    this.state.customers = this.props.customers;
    this.state.op = this.props.op;
  }
  onActionButtonClick(operator, action){
    if (isNaN(Number(operator))) {
      var operators = this.state.operators.slice();
      var product = operators.find((element) => {
        return element.id === operator;
      })
      var index = this.state.operators.indexOf(product);
      this.state.operators.splice(index, 1);
      this.setState(this.state.operators);
    } else {
      javascript:location.href = window.location.href.replace(/(assignment_form).*/, "delete_assignment?id="+ operator+"&group_id=" + this.state.group_id);    
    } 
  }
  handleGroupSelect(group_id){   
    request = this.state.request;
    request.url = request.url.replace(/(\?|#|$).*/, "?group_id="+ group_id.value+"&from_react=true");
    fetchData = new FetchData(request);
    this.setState({isFetching:true})
    fetchData.execute()
    .then(response => {
      return response.json().then(res => ({ body: res, id: response.id, ok: response.ok }))
     })
     .then(response => {
       if(response.ok) {
        this.setState({operators: response.body.operators, group_id: response.body.group_id, account_manager: response.body.account_manager, customers: response.body.customers});
       } 
     })
     .catch(error => {
       console.log(error);
     });
  };
  handleAddEvent(evt) {
    var id = (+ new Date() + Math.floor(Math.random() * 999999)).toString(36);
    var product = {
      id: id,
      user_id: '',
      operator_id: "",
      name: "",
      customers_list: [],
      available_operators: this.state.available_operators,
    }
    this.state.operators.push(product);
    this.setState(this.state.operators);
  }
  handleSubmit(){  
    request = this.state.update_request;
    request.url = request.url.concat("?group_id=").concat(this.state.group_id.toString());
    request.body= {operator: this.state.operators};
    fetchData = new FetchData(request);
    this.setState({isFetching:true})
    fetchData.execute()
    .then(response => {
      return response.json().then(res => ({ body: res, id: response.id, ok: response.ok }))
     })
     .then(response => {
       if(response.ok) {
        javascript:location.href = window.location.href.replace(/(assignment_form).*/, "?group_id="+ response.body.group_id);
       } else {
        javascript:location.href = window.location.href;
       }
     })
     .catch(error => {
       console.log(error);
     });
  }
  handleAddRowChange(evt, id){  
    event.preventDefault();
    var operators = this.state.operators.slice();
    var new_operators = operators.map(function(product) {
    for (var key in product) {  
      if (id == product.id) {
        product.user_id = evt.value;
      }
    }
    return product;
    });
    this.setState({operators:new_operators});
  }
  handleUpdate(evt){  
    event.preventDefault();
    var options = evt.options;
    var value = [];
    for (var i = 0, l = options.length; i < l; i++) {
      if (options[i].selected) {
        value.push(options[i].value);
      }
    }
    var operators = this.state.operators.slice();
    var new_operators = operators.map(function(product) {
    for (var key in product) {  
      if (product.id.toString() == evt.id.toString()) {
        product.customers_list = value;
      }
    }
    return product;
    });

    this.setState({operators:new_operators});
  }
  handleBack(){
    javascript:location.href =  window.location.href.replace(/(operators).*/,"operators");
  }
  handleProductTable(evt) {
    var item = {
      id: evt.target.id,
      name: evt.target.name,
      value: evt.target.value
    };
    var operators = this.state.operators.slice();
    var new_operators = operators.map(function(product) {
    for (var key in product) {
      if (key == item.name && product.id == item.id) {
        product[key] = item.value;
      }
    }
    return product;
  });
    this.setState({operators:new_operators});
  };
  render() {
    return (
      <div>
        <h2>Edit Operator assignment</h2>
        <span className="right" style={{ color: '#B4593D'}} onClick={this.handleBack.bind(this)}>« Back to operators</span>
        <div className="ctSettings threeCol">
          <Chosen id="group_id" defaultVal={this.props.group_id} type="groups" items={this.props.groups} label={<b>Group: </b>} width="100px"
          onChange={this.handleGroupSelect.bind(this)} className="chosen pull-left"/><br/><br/>
          <span><b>Account Manager: </b> {this.state.account_manager}</span>
          <ProductTable onProductTableUpdate={this.handleProductTable.bind(this)} className="data zebra" 
          onChange={this.handleUpdate.bind(this)} onRowAddChange={this.handleAddRowChange.bind(this)} 
          onRowAdd={this.handleAddEvent.bind(this)} operators={this.state.operators} 
          available_operators={this.state.available_operators} customers={this.state.customers} op={this.state.op}
          filterText={this.state.filterText} onActionButtonClick ={(selectedService, action) =>this.onActionButtonClick(selectedService, action)}/>
          <div className="clear" className="button pull-right">
            <SXButton onClick={this.handleSubmit.bind(this)}/>
          </div>
        </div>
      </div>
    );
  }
}

class ProductTable extends React.Component {
  render() {
    var onProductTableUpdate = this.props.onProductTableUpdate;
    var filterText = this.props.filterText;
    var rowUpdate = this.props.onChange;
    var rowAddChange = this.props.onRowAddChange;
    var onActionButtonClick = this.props.onActionButtonClick;
    var available_operators = this.props.available_operators;
    var customers = this.props.customers;  
    var op = this.props.op;  
    var product = this.props.operators.map(function(product) {
      if (product.name.indexOf(filterText) === -1) {
        return;
      }
      return (<ProductRow onProductTableUpdate={onProductTableUpdate}  
        product={product} onChange={rowUpdate.bind(this)} onRowAddChange={rowAddChange.bind(this)} 
        key={product.id} available_operators={available_operators} customers={customers} 
        onActionButtonClick ={(selectedService, action) => onActionButtonClick(selectedService, action)}/>)
    });
    return (
      <div> 
        <table className={this.props.className}>
          <thead>
            <tr>
              <th>Name</th>
              <th>Customers</th>
              <th>Action</th>
            </tr>
          </thead>
          <tbody>
            {product}
          </tbody>
        </table>

        {((op == true) ? false : (available_operators.length != 1)) ? 
        (<a href="#" onClick={this.props.onRowAdd} className="pull-left"  style={{ color: '#B4593D' }}> + Add Operator</a>) :
        null }       
      </div>
    );
  }
}

class ProductRow extends React.Component {
  render() {
    return (
      <tr>
      <td>
        { this.props.product.operator_id == '' ?
          (
            <Chosen id="user" type="user_list" defaultVal="" className="chosen-select" multiple={false} width="230px"
            items={this.props.available_operators} onChange={(e, id)=> this.props.onRowAddChange(e, this.props.product.id)}/> 
          ) :     
          (
            <NonEditableCell onProductTableUpdate={this.props.onProductTableUpdate} cellData={{
              "type": "name",
              value: this.props.product.name,
              id: this.props.product.id
          }}/>)
        }
        </td>
        <td>
         <Chosen id={this.props.product.id} multiple={true} className="chosen-select" width="440px"
         defaultVal={this.props.product.customers_list} type="customers_list" 
         items={this.props.customers} onChange={(e)=> this.props.onChange(e)} />         
        </td>
        <td className="del-cell">
         <i className="fa fa-minus-square fa-fw" id ={this.props.product.id}  aria-hidden="true" title="Delete" onClick={(id) =>  this.props.onActionButtonClick(this.props.product.id, "delete")}></i> 

        </td>
      </tr>
    );
  }
}
class NonEditableCell extends React.Component {
  render() {
    return (
        <p>{this.props.cellData.value}</p>
    );
  }
}

class SSOListView extends React.Component
{
	constructor(props){
		super(props);
		this.state = {
			items: this.props.items,
			tableVars : this.props.tableVars,
  	}
		
	}

	
 render(){
  
 		return(

      <React.Fragment>
      <div>
      {
        this.props.searchView == false ? (<ListTable 
        onShowClicked={(selectedRow)=>this.props.onShowClicked(selectedRow)}
        tableVars = {this.state.tableVars} 
        items = {this.state.items} 
        onActionButtonClick ={(selectedRow, action) =>this.props.onActionButtonClick(selectedRow, action)}/>) 
        :(<PaginatedListTable onShowClicked={(selectedRow)=>this.props.onShowClicked(selectedRow)}
        tableVars = {this.state.tableVars} 
        items = {this.state.items} 
        onActionButtonClick ={(selectedRow, action) =>this.props.onActionButtonClick(selectedRow, action)}/>)
      }
      	
        </div>
      </React.Fragment>
      );
	}
	
}

class PaginatedListTable extends React.Component{

	constructor(props){
		super(props);
		
		this.state={
			items: this.props.items,
      		currentPage: 1,
      		itemsPerPage: 30
		}
		this.handleClick = this.handleClick.bind(this);
	}
	handleClick(event) {
    	this.setState({
     		 currentPage: Number(event.target.id)
    	});
	}

    render() {
    const { items, currentPage, itemsPerPage } = this.state;

    // Logic for displaying items
    const indexOfLastItem = currentPage * itemsPerPage;
    const indexOfFirstItem = indexOfLastItem - itemsPerPage;
    const currentItems = items.slice(indexOfFirstItem, indexOfLastItem);
    const renderItems = <ListTable 
    onShowClicked={(selectedRow)=>this.props.onShowClicked(selectedRow)}
    items={currentItems}
    tableVars={this.props.tableVars}
    onActionButtonClick ={(selectedRow, action) =>this.props.onActionButtonClick(selectedRow, action)}/>
   

    // Logic for displaying page numbers
    const pageNumbers = [];
    for (let i = 1; i <= Math.ceil(items.length / itemsPerPage); i++) {
      pageNumbers.push(i);
    }

    const renderPageNumbers = pageNumbers.map(number => {
      return (
        <li
          key={number}
          id={number}
          onClick={this.handleClick}
        >
          {number}
        </li>
      );
    });

    return (
      <div>
        <ul>
          {renderItems}
        </ul>
        <ul id="page-numbers">
          {renderPageNumbers}
        </ul>
      </div>
    );
  }
}

const ListTable = (props) => {

  return (
    <React.Fragment>
      <SXTable striped hover>
        <ListTableHeader tableVars = {props.tableVars} />
        {
          props.items.length == 0 ? (<tbody><tr><td>&nbsp; </td><td> </td><td> &nbsp;</td> <td>&nbsp;</td> <td><h5> No relevant service orders found </h5></td> <td>&nbsp; </td> <td>&nbsp; </td></tr></tbody>)
          :
          (
            <ListTableRows 
            onShowClicked={(selectedRow)=>props.onShowClicked(selectedRow)} 
            tableVars = {props.tableVars}
            items = {props.items} 
            onActionButtonClick={(selectedRow, action)=>props.onActionButtonClick(selectedRow, action)}/>
          )
        }
        
      </SXTable>
    </React.Fragment>
  );
}

const ListTableHeader = (props) => {
  return (
    <thead>
      <tr>
        {props.tableVars.map((tableVar) => (<th key={tableVar.table_header} >{tableVar.table_header}</th>))}
      </tr>
    </thead>
  );
}

const ListTableRows = (props) => {
	return <tbody>{props.items.map((listObj, index) => (
    <ListTableRow 
    onShowClicked={(selectedRow)=>props.onShowClicked(selectedRow)} 
    key={index} 
    item={listObj}
    tableVars = {props.tableVars}
    id ={index}
    onActionButtonClick={(selectedRow, action)=>props.onActionButtonClick(selectedRow, action)} />))}</tbody>;
}

const ListTableRow = (props) => {
  var Button = ReactBootstrap.Button;
  let DeleteButtonTitle = props.cancelButtonTitle? props.cancelButtonTitle : "Cancel";
  return (
  		
      <React.Fragment>
  		{Object.keys(props.item).map((it,index)  => ( 		
     	  <tr key={index}>{props.tableVars.map(tableVar => (	
          <td key={tableVar.table_header}>
          {
              		tableVar.bool ? 
                  (
              		  props.item[it][tableVar.api_field] ? (<i className="fa fa-check" style={{"color": "green"}}></i>):( null )
            		  ) : 
            		  (
            			 tableVar.link ? 
                   ( 
                      props.item[it]["holds_present"] ? 
                      (
                        <Button variant="link" onClick={(e)=> props.onShowClicked(props.item[it])}>{props.item[it][tableVar.api_field]} <SXHoldButton title = {props.item[it]["holds_title"]} object= {"SSO"}/> </Button>
                      )
                      :
                      (
                        <Button variant="link" onClick={(e)=> props.onShowClicked(props.item[it])}>{props.item[it][tableVar.api_field]}</Button>
                      ) 
                   ) 
                   :
                   (
                    tableVar.table_header == "Actions"?
                     ( 
                      <AddNewActionButtons  
                      actionButtonList = {props.item[it]["actionButtonList"]}
                      id ={props.id}
                      onActionButtonClick={(action)=>props.onActionButtonClick(props.item[it], action)}/>
                     ):
                     (
                      props.item[it][tableVar.api_field])
                     )
              		 )
          }
          </td>))}
        </tr>))} 
      </React.Fragment>
   
    
  );
}
const AddNewActionButtons = (props)=>{
  const actionButtonList = props.actionButtonList;
  var Button = ReactBootstrap.Button;
  var Row = ReactBootstrap.Row;
  var Col = ReactBootstrap.Col;
  return(
    <div className="actionButtons">
    <Row>
    
    {
      actionButtonList.map((button, index)=>(button.show == true? (
        button.privileges ? 
        ( 
          <IfAuthorized key={"privilege_for_"+button.key} 
            privileges={button.privileges} 
            displayForNotAuthorized={DisplayForNotAuthorizedNull} >
            <div key={button.key} className="no-pad"> 
              <Col className="px-2" >
                {
                  button.image ?
                  ( <img src={button.src}
                    id = {button.key} 
                    className ={button.className}
                    title ={button.title}
                    onClick={(id)=>props.onActionButtonClick( button.action)} />
                  ): 
                  (
                    <SXActionButton 
                    className={button.className} 
                    title={button.title} 
                    onActionButtonClick={(action)=>props.onActionButtonClick(action)}
                    action={button.action} />
                  )
                }
              </Col>
            </div>
          </IfAuthorized>
        )
        : 
        (
          <div key={button.key} className="no-pad">
            <Col className="px-2">
              <SXActionButton  className={button.className} title={button.title} aria-hidden="true" onActionButtonClick={(action)=>props.onActionButtonClick(action)} action={button.action} />
            </Col>
          </div>
        ))
      :null
      )
      )
    }
   
    </Row></div>
    );
}
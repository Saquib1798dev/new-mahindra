<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform" xmlns:msxsl="urn:schemas-microsoft-com:xslt" xmlns:ext="http://exslt.org/common">
  <xsl:output method="html"/>

  <xsl:variable name="maxtrip">
    <xsl:for-each select="/invoice/transport-orders/transport-order/lrs/lr/*[starts-with(local-name(), 'postion')]">
      <xsl:sort select="." data-type="number" order="descending"/>
      <xsl:if test="position() = 1">
        <xsl:value-of select="."/>
      </xsl:if>
    </xsl:for-each>
  </xsl:variable>

  <xsl:variable name="maxlrs">
    <xsl:for-each select="/invoice/transport-orders/transport-order/*[starts-with(local-name(), 'postion')]">
      <xsl:sort select="." data-type="number" order="descending"/>
      <xsl:if test="position() = 1">
        <xsl:value-of select="."/>
      </xsl:if>
    </xsl:for-each>
  </xsl:variable>

  <xsl:variable name="max">
    <xsl:choose>
      <xsl:when test="$maxtrip != ''">
        <xsl:value-of select="$maxtrip"/>
      </xsl:when>
      <xsl:otherwise>
        <xsl:value-of select="$maxlrs"/>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:variable>

  <xsl:template match="/invoice">
    <xsl:apply-templates mode="first-page" select=".">
      <xsl:with-param name="invoicename" select='"Original for Recipient"'/>
    </xsl:apply-templates>
    <div class="clear"></div>
    <p style="page-break-before: always;"/>
    <xsl:apply-templates mode="first-page" select=".">
      <xsl:with-param name="invoicename" select='"Duplicate for Supplier"'/>
    </xsl:apply-templates>
    <div class="clear"></div>

    <xsl:variable name="customername" select="customer-name" />
    
    <!-- <p style="page-break-before: always;" /> -->
    <xsl:variable name="total-freight-charges" select="sum(transport-orders/transport-order/charges/freight-charge)"/>
    <xsl:variable name="total-loading-charges" select="sum(transport-orders/transport-order/charges/loading-charge)"/>
    <xsl:variable name="total-lr-charges" select="sum(transport-orders/transport-order/charges/lr-charge)"/>
    <!--<xsl:variable name="totalcharge" select="sum(transport-orders/transport-order/total-charge)"/>-->
    <xsl:variable name="totalcharge" select="(*/../total-charge)"/>
    <xsl:variable name="chargableweightinkgs" select="sum(transport-orders/transport-order/chargable-weight-in-kgs)" />

    <div class="chapter">
      <xsl:apply-templates mode="second-page-heading" select="."/>
      <xsl:for-each select="transport-orders/transport-order">
        
        <xsl:apply-templates mode="second-page-details" select=".">
          <xsl:with-param name="pos" select="position()"/>
          <xsl:with-param name="consignor" select="$customername"/>
        </xsl:apply-templates>
        <xsl:if test= "position() = last()">
          <table class="visible_table" style="width:190%">
            <tr style="font-size:7.5px;">
              <!--<td colspan = "14" style="text-align:right; width: 400px;  word-break: break-all;">-->
              <td style="text-align:right; word-break: break-all;"><b>Total</b></td>
              <td style="text-align:right; width:49px;  word-break: break-all;">
                 <b><xsl:value-of select='format-number($chargableweightinkgs, "0.00")'/></b>
              </td>
              <xsl:for-each select="../../charges">

                <xsl:for-each select="*">
                  <xsl:if test="is-tax-line = 'false'">
                    <td style="text-align:right; width:59px;  word-break: break-all;">
                      <b><xsl:value-of select="format-number(translate(number(amount), 'aN', '0'), '##,##0.00')"/></b>
                    </td>
                  </xsl:if>
                </xsl:for-each>

              </xsl:for-each>

              <td style="text-align:right; width:60px;  word-break: break-all;">
                <b><xsl:value-of select='format-number($totalcharge, "##,##0.00")'/></b>
              </td>
            </tr>
          </table>
        </xsl:if>
        
        <xsl:if test= "position() = last()">
          <p style="text-align: right"></p>
        </xsl:if>
      </xsl:for-each>
    </div>
   <!--  <style>

      @media print{@page {size: landscape}}
      .first
        { 
          width: 100%;
          height: 820px;
          padding: 80px 70px 70px 100px;
          -webkit-transform: rotate(-90deg);
          -moz-transform:rotate(-90deg);
          filter:progid:DXImageTransform.Microsoft.BasicImage(rotation=3);
        }
    </style> -->
  </xsl:template>

  <!--"first-page"-->
  <xsl:template match="*" mode="first-page" >
    <xsl:param name="invoicename"/>
    <xsl:variable name="total-freight-charges" select="sum(transport-orders/transport-order/charges/freight-charge)"/>
    <xsl:variable name="totalcharge" select="*/../total-charge"/>
    <xsl:variable name="chargableweightinkgs" select="sum(transport-orders/transport-order/chargable-weight-in-kgs)" />
    <div class="header">
      <div class="first">
        <table class="invisible_table" style="width:150%;">
          <tr>
            <td style="width:20%; float: left; margin-left: 80px;"><center><img src = "{logo}" width="200px" height="75px"></img></center></td>
            <td style="vertical-align: bottom; font-size: 20px; width:55%;"></td>
            <td style="width:35%;">
              <span style="text-align: justify;-moz-text-align-last: center; text-align-last: right;">
                <xsl:value-of select="vendor-address-code"/><br />
                <xsl:value-of select="vendor-address-line1"/>&#160;
                <xsl:value-of select="vendor-address-line2"/>&#160;
                <xsl:value-of select="vendor-address-line3"/>&#160;
                <xsl:value-of select="vendor-city-name"/>&#160;
                <xsl:value-of select="vendor-pin"/><br />
                State: <u><xsl:value-of select="vendor-state"/></u>&#160;State Code: <u><xsl:value-of select="vendor-state-code"/></u> 
              </span>
            </td>
            <td style="vertical-align: middle; width:40%;"></td>
          </tr>
          <tr><td colspan="4"><hr style="border-top:;width: 85%;"/></td></tr>
          <tr><td colspan="4" style="float: left;"><xsl:value-of select="$invoicename"/></td></tr>
          <tr>
            <td style="width:20%; float: left"></td>
            <td style="vertical-align: bottom; font-size: 20px;"><center><b>TAX INVOICE</b></center></td>
            <td style="width:22%;"></td>
            <td style="vertical-align: middle; width:40%;"></td>
          </tr>
        </table>
      </div>
      <div class="primary" style="width: 100mm;">
        <table class="invisible_table">
          <!--<tr><td>To,</td></tr>-->
          <tr><td><u><xsl:value-of select="customer-name"/></u></td></tr>
          <tr><td><u><xsl:value-of select="customer-address-line1"/></u></td></tr>
          <tr><td><u><xsl:value-of select="customer-address-line2"/></u></td></tr>
          <tr><td><u><xsl:value-of select="customer-city-name"/></u> - <xsl:value-of select="customer-pin"/></td></tr>
          <tr><td>State: <xsl:value-of select="customer-state"/>  State Code: <xsl:value-of select="customer-state-code"/></td></tr>
        </table>
      </div>
      <div class="clear"></div>
      <div class="primary" style="width: 90%">
        <table class="invisible_table">
          <tr><td><b>Customer PAN No :</b></td><td><xsl:value-of select='customer-tin'/></td></tr>
          <tr><td><b>Customer GSTIN :</b></td><td><xsl:value-of select='customer-gst-number'/></td></tr>
          <tr><td><b>Place of Supply (City, State) :</b></td><td><xsl:value-of select='customer-city-name'/></td></tr>
          <tr><td><b>Address of Delivery (City, State) :</b></td><td><xsl:value-of select='customer-city-name'/></td></tr>
	  <tr><td><b>GST payable under reverse charge :</b></td><td>No</td></tr>
		  <!--<td><xsl:value-of select='gst-payable-under-reverse-charge'/></td></tr>-->
          <tr><td><b>IRN number :</b></td><td><xsl:value-of select='additional-ref/irn_number'/></td></tr>
        </table>
      </div>
      <div class="clear"></div>
    <table class="invisible_table">
      <tr><td colspan="3"></td></tr>
      <tr>
        <td><xsl:value-of select='additional-notes-1'/></td>
        <td><xsl:value-of select='additional-notes-2'/></td>
        <td><xsl:value-of select='additional-notes-3'/></td>
      </tr>
    </table>
    <div class="clear"></div>
    <hr style="border-top:;width: 85%;"/>
    <div class="primary" style="width:75mm !important; font-size: 11px;">
      <table class="invisible_table">
        <!-- <tr>Dupli -->
        <tr>
          <td><b>Invoice # : </b></td>
          <xsl:choose>
            <xsl:when test="number != ''">
              <td><xsl:value-of select='number'/></td>
            </xsl:when>
            <xsl:otherwise>
              <td><xsl:value-of select='id'/></td>
            </xsl:otherwise>
          </xsl:choose>
        </tr>
        <tr>
          <td><b>Invoice Date :</b></td>
          <td><xsl:value-of select='invoice-date'/></td>
        </tr>
      </table>
    </div>
      <div class="secondary" style="width:94mm !important; font-size: 11px;">
        <table class="invisible_table">
          <tr><td><b>PAN No :</b></td><td><xsl:value-of select='tin'/></td></tr>
          <tr><td><b>GSTIN :</b></td><td><xsl:value-of select='vendor-gst-number'/></td></tr>
          <tr><td><b>CIN No :</b></td><td><xsl:value-of select='cst-number'/></td></tr>
          <tr><td><b>Nature of Services :</b></td><td><b><xsl:value-of select='contract-service-description'/></b></td></tr>
          <tr><td><b>HSN :</b></td><td><xsl:value-of select='contract-service-code'/> <!--- <xsl:value-of select='contract-service-description'/>--></td></tr>
        </table>
      </div>
      <div class="clear"></div>
            
      <table class="visible_table" style="width: 90%;">
        <tr>
          <td><center>SR. No.</center></td>
          <td style="width:70%;"><center>Description</center></td>
          <td><center>Rate</center></td>
          <td><center>Total Amount</center></td>
        </tr>

        <xsl:variable name="invoice" select="/invoice"/>
        <xsl:variable name="sortedcopy">
          <xsl:for-each select="charges">
            <xsl:sort select="is-tax-line"/>
            <xsl:copy-of select="current()"/>
          </xsl:for-each>
        </xsl:variable>
        <xsl:variable name="sorted_to" select="ext:node-set($sortedcopy)" />
        
        <!--<xsl:for-each select="charges">-->
        <xsl:for-each select="$sorted_to/charges">
          <xsl:for-each select="*">
            <xsl:sort select="is-tax-line"/>
            <tr>
              <td><xsl:value-of select='position()'/></td>
              <td>
                <b>                  
                  <xsl:choose>
                    <xsl:when test= "type = 'igst_tax'">IGST (Integrated Tax)</xsl:when>
                    <xsl:when test= "type = 'cgst_tax'">CGST (Central Tax)</xsl:when>
                    <xsl:when test= "type = 'sgst_tax'">SGST (State Tax)</xsl:when>
                    <xsl:when test="is-tax-line = 'false'">                      
                      <xsl:choose>
                        <xsl:when test= "display-name = 'Freight charge'">Freight Charges as per Annexure</xsl:when>
                        <xsl:when test= "display-name != 'Freight charge'"><xsl:value-of select='display-name'/></xsl:when>
                      </xsl:choose>
                    </xsl:when>
                  </xsl:choose>
                </b>
              </td>
              <td style="text-align:right;">
                <xsl:if test="is-tax-line = 'true'">
                  <xsl:choose>
                    <!--<xsl:when test= "type = 'igst_tax'"><xsl:value-of select='../../igst-percentage'/>%</xsl:when>
                    <xsl:when test= "type = 'cgst_tax'"><xsl:value-of select='../../cgst-percentage'/>%</xsl:when>
                    <xsl:when test= "type = 'sgst_tax'"><xsl:value-of select='../../cgst-percentage'/>%</xsl:when>-->                    
                    <xsl:when test= "type = 'igst_tax'"><xsl:value-of select='$invoice/igst-percentage'/>%</xsl:when>
                    <xsl:when test= "type = 'cgst_tax'"><xsl:value-of select='$invoice/cgst-percentage'/>%</xsl:when>
                    <xsl:when test= "type = 'sgst_tax'"><xsl:value-of select='$invoice/cgst-percentage'/>%</xsl:when>
                  </xsl:choose>
                </xsl:if>
              </td>
              <td style="text-align:right;"><xsl:value-of select='format-number(amount, "##,##0.00")'/></td>
            </tr>            
          </xsl:for-each>
        </xsl:for-each>
        <tr>
          <td></td>
          <td><b>Total</b></td>
          <td></td>
          <td style="text-align:right;"><strong><xsl:value-of select='format-number(*/../total-charge, "##,##0.00")'/></strong></td>
        </tr>
        <xsl:if test="../show-advance-paid = 'true'">
          <tr>
            <td></td>
            <td><strong>Advance Paid</strong></td>
            <td></td>
            <td class="amount" style="text-align:right;"><strong><xsl:value-of select='format-number(../total-advance-paid, "##,##0.00")'/></strong></td>
          </tr>
          <tr>
            <td></td>
            <td><strong>Balance Payable</strong></td>
            <td></td>
            <td class="amount" style="text-align:right;"><strong><xsl:value-of select='format-number(../total-balance-payable, "##,##0.00")'/></strong></td>
          </tr>
        </xsl:if>          
      </table>
      <br/>
      <div class="clear"></div>
      <b class="total-charges">Rupees : </b><u class="total-charges"><xsl:value-of select='total-charge-in-words'/></u><br/><br/>
        <b class="total-charges">Terms and Conditions :</b><br/>
        <p class ="terms-condition-content">
          1. All Payments by cheques / drafts in favor of "<xsl:value-of select="vendor-name"/>” should be crossed to payees account.<br/>
          2. No Claims and / or discrepancy if any shall be considered unless brought to the notice of the company in writing within 3 days of the receipt of the bill.<br/>
          3. Dispute if any shall be subjected to the jurisdiction of Mumbai Courts only.
        </p>

          <style>
            /* CSS styles */
            .declaration-content {
              font-size: 9.4pt;
            }

            .declaration{
              font-size: 9.4pt;
            }

            .head-offc-address{
              font-size: 9pt;
            }

            .terms-condition-content{
              font-size: 7.4pt;
              width: 92%;
            }

            .total-charges{
              font-size: 7.4pt;
            }

            @page landscape{
              size: a4 landscape;
            }

            @media print {

              .header {
                <!-- padding: 30px; -->
              }

              .chapter{
                page: landscape;
                width: 80%;
                height: 820px;
                padding: 80px 70px 70px 100px;
              }  
            }

          </style>
          <p class="declaration-content">
            <br/>
            <b style="text-align:right; font-size: 7.4pt;"> Declaration :</b>
            <p class="declaration">'I/We hereby declare that though our aggregate turnover in any preceding financial year from 2017-18 onwards is more than the aggregate turnover notified under sub-rule (4) of rule 48, we are not required to prepare an invoice in terms of the provisions of the said sub-rule'.
            </p>
            <p class="declaration">'I/we have taken registration under the CGST Act 2017 and have exercised the option to pay tax on services of Goods Transport Agency in relation to transport of goods supplied by us during the Financial year <xsl:value-of select='invoice-date-fin-year'/> under forward charge'
            </p>
            <br/>
            <br/>
            <p class="declaration">For <b><xsl:value-of select="vendor-name"/>.</b><br/><br/><br/><br/><br/>
            (Authorised Signatory)<br/><br/></p>
            <p class="head-offc-address">
              <b>Head Office address : </b><xsl:value-of select="service-provider-address-text"/><br/>
              <b>Regd office address : </b>Mahindra Logistics Ltd, Mahindra  Towers, P.K.Kurne Chowk, Worli, Mumbai-400018.
            </p>
          </p>

      <div class="clear"></div>
    </div>
  </xsl:template>

    <xsl:variable name="invoiceid">
      <xsl:choose>
        <xsl:when test="invoice/number != ''">
          <xsl:value-of select='invoice/number'/>
        </xsl:when>
        <xsl:otherwise>
          <xsl:value-of select='invoice/id'/>
        </xsl:otherwise>
      </xsl:choose>
    </xsl:variable>

    <xsl:variable name="invoicedate">
      <xsl:value-of select="invoice/invoice-date" />
    </xsl:variable>

  <xsl:template match="*" mode="second-page-heading" >
    <table class="invisible_table" style="width:191%;">
      <tr>
        <td style="vertical-align: top;width:100%;">
          <center>
            <b>ANNEXURE</b>
          </center>
        </td>
      </tr>
    </table>
    <table class="invisible_table" style="width:181%;">
      <tr>
        <td style="width:80px;"><b>Invoice # : </b></td>
        <td style="width:250px;"><xsl:value-of select='$invoiceid'/></td>
        <!--<xsl:choose>
        <xsl:when test="number != ''">
          <td><xsl:value-of select='number'/></td>
        </xsl:when>
        <xsl:otherwise>
          <td><xsl:value-of select='id'/></td>
        </xsl:otherwise>
      </xsl:choose>-->
        <td style="width:60%;"></td>
        <td style="width:120px;"><b>Invoice Date :</b></td>
        <td style="width:100px;"><xsl:value-of select='$invoicedate'/></td>
      </tr>
    </table>
    <br/>
    <table class="visible_table" style="width:190%;">
      <tr style="font-size:7.5px;">
        <td style="width:15px;  word-break: break-all;"><b>Sr. No</b></td>
        <td style="width:50px;  word-break: break-all;"><b>GCN#</b></td>
        <td style="width:65px;  word-break: break-all;"><b>Name of Consignor</b></td>
        <td style="width:80px;  word-break: break-all;"><b>Lr#/VHC#</b></td>
        <td style="width:60px;  word-break: break-all;"><b>Booking Date</b></td>
        <td style="width:60px;  word-break: break-all;"><b>Product Invoice No</b></td>
        <td style="width:60px;  word-break: break-all;"><b>Delivery Date</b></td>
        <td style="width:60px;  word-break: break-all;"><b>Vehicle Registration Number</b></td>
        <td style="width:60px;  word-break: break-all;"><b>Vehicle Type</b></td>
        <td style="width:80px;  word-break: break-all;"><b>Place of <br />Orgin</b></td>
        <td style="width:80px;  word-break: break-all;"><b>Place of <br />Destination</b></td>
        <td style="width:80px;  word-break: break-all;"><b>Name of Consignee</b></td>
        <td style="width:65px;  word-break: break-all;"><b>Details of good <br />transported</b></td>
        <td style="width:60px;  word-break: break-all;"><b>Service Option</b></td>
        <td style="width:15px;  word-break: break-all;"><b>PCS</b></td>
        <td style="width:40px;  word-break: break-all;"><b>Weight (KGS)</b></td>
        <td style="width:50px;  word-break: break-all;"><b>Billable Weight (KGS)</b></td>
        <xsl:for-each select="charges">
          <xsl:for-each select="*">
            <xsl:if test="is-tax-line = 'false'">
              <td style="width:60px; word-break: break-all;"><b><xsl:value-of select='display-name'/></b></td>
            </xsl:if>
          </xsl:for-each>
        </xsl:for-each>
        <td style="width:60px;  word-break: break-all;"><b>Total Charges</b></td>
      </tr>
    </table>
  </xsl:template>

  <xsl:template match="*" mode="second-page-details" >
    <xsl:param name="pos"/>
    <xsl:param name="consignor"/>
    <xsl:variable name="freight-charge" select="translate(number(charges/freight-charge), 'aN', '0')"/>
    <xsl:variable name="loading-charge" select="translate(number(charges/loading-charge), 'aN', '0')"/>
    <xsl:variable name="lr-charge" select="translate(number(charges/lr-charge), 'aN', '0')"/>
    <xsl:variable name="totalcharge" select="translate(number(total-charge), 'aN', '0')"/>
    <!--<xsl:variable name="total-weight" select="sum(lrs/lr/weight-in-tonnes)"/>-->
    <xsl:variable name="total-weight" select="sum(lrs/lr/weight-in-kgs)"/>
    
    <table class="visible_table" style="width:190%;">
      <tr keep-together.within-page="always" style="font-size:7.5px;">
        <td style="width:15px;  word-break: break-all;"><xsl:value-of select="$pos"/></td>
        <td style="width:50px;  word-break: break-all;">
          <xsl:choose>
            <xsl:when test="type = 'AttachedVehicleOrder'">
              <xsl:choose>
                <xsl:when test="number != ''">
                  <xsl:value-of select='number'/>
                </xsl:when>
                <xsl:otherwise>
                  <xsl:value-of select='id'/>
                </xsl:otherwise>
              </xsl:choose>
            </xsl:when>
            <xsl:otherwise>
              <xsl:value-of select='trip-number'/>
            </xsl:otherwise>
          </xsl:choose>
        </td>
        <td style="width:65px"><font style="font-size: 7.5px;"><xsl:value-of select="consignor-company-name"/></font></td>
        <td style="width:80px;  word-break: break-all;">
          <xsl:if test= "type != 'TripOrder' and type != 'AttachedVehicleOrder'">
            <xsl:value-of select='number'/>
          </xsl:if>
        </td>
        <td style="width:60px;  word-break: break-all;"><xsl:value-of select="ready-for-pickup-at" /></td>
        <td style="width:60px;  word-break: break-all;"><xsl:value-of select='product-invoice-number'/></td>
        <td style="width:60px;  word-break: break-all;"><xsl:value-of select="delivered-at" /></td>
        <td style="width:60px;  word-break: break-all;"><xsl:value-of select='vehicle-number'/></td>
        <td style="width:60px;  word-break: break-all;"><xsl:value-of select='truck-type'/></td>
        <td style="width:80px;  word-break: break-all;"><xsl:value-of select='consignor-city'/></td>
        <td style="width:80px;  word-break: break-all;"><xsl:value-of select='consignee-city'/></td>
        <td style="width:80px;  word-break: break-all;"><font style="font-size: 7.5px;"><xsl:value-of select='consignee-company-name'/></font></td>
        <td style="width:65px"><font style="font-size: 7.5px;"><xsl:value-of select="substring-before(product-name,':')" /></font></td>
        <td style="width:60px;  word-break: break-all;"><xsl:value-of select='service-option'/></td>
        <td style="text-align: right; width:15px;  word-break: break-all;"><xsl:value-of select='number-of-packages'/></td>
        <td style="text-align: right; width:40px;  word-break: break-all;">
          <xsl:choose>
            <xsl:when test= "$total-weight != 0">
              <xsl:value-of select="format-number($total-weight, '#0')"/>
            </xsl:when>
            <xsl:otherwise>
              <xsl:value-of select="format-number(weight-in-kgs, '#0')"/>
            </xsl:otherwise>
          </xsl:choose>
        </td>
        <td style="text-align: right; width:50px;  word-break: break-all;">
          <xsl:choose>
            <xsl:when test="rating-rule-freight-charge = 0">
              <xsl:variable name="billable-weight" select="rating-rule-higher-unit-limit"/>
              <xsl:value-of select="translate(number(format-number($billable-weight, '#0.00')), 'aN', '0')"/>
            </xsl:when>
            <xsl:otherwise>

              <xsl:choose>
                <xsl:when test="$freight-charge &gt; rating-rule-min-charge">
                  <xsl:variable name="billable-weight" select="$freight-charge div rating-rule-freight-charge"/>
                  <xsl:value-of select="translate(number(format-number($billable-weight, '#0.00')), 'aN', '0')"/>
                </xsl:when>
                <xsl:otherwise>
                  <xsl:variable name="billable-weight" select="rating-rule-min-charge div rating-rule-freight-charge"/>
                  <xsl:value-of select="translate(number(format-number($billable-weight, '#0.00')), 'aN', '0')"/>
                </xsl:otherwise>
              </xsl:choose>

            </xsl:otherwise>
          </xsl:choose>
        </td>

        <xsl:for-each select="../../charges">
          <xsl:for-each select="*">
            <xsl:variable name="nodename" select="name()"/>
            <xsl:variable name="istaxline" select="is-tax-line"/>

            <xsl:if test="$istaxline = 'false'">
              <td style="text-align: right; width:60px;  word-break: break-all;">

                <xsl:for-each select="../../transport-orders/transport-order[$pos]/charges/*">
                  <xsl:variable name="current_nodename" select="name()"/>
                  
                  <xsl:if test="$current_nodename = $nodename">
                    <xsl:variable name="amt" select="."/>
                    <xsl:value-of select="format-number(translate(number($amt), 'aN', '0'), '##,##0.00')"/>
                  </xsl:if>

                  <xsl:for-each select="*">
                    <xsl:variable name="notes_nodename" select="name()"/>

                    <xsl:if test="$notes_nodename = $nodename">
                      <xsl:variable name="note" select="."/>
                      <xsl:if test="$note != ''">
                        <br />(<xsl:value-of select="."/>)
                      </xsl:if>
                    </xsl:if>
                  </xsl:for-each>
                  
                </xsl:for-each>
              </td>
            </xsl:if>
          </xsl:for-each>
        </xsl:for-each>

        <td style="text-align: right; width:60px;  word-break: break-all;"><xsl:value-of select="format-number($totalcharge, '#0.00')" /></td>
      </tr>
    </table>

    <xsl:if test= "postion mod 20 = 0">
      <xsl:choose>
        <xsl:when test= "$max mod 20 &lt; 10">
          <p style="text-align: right">
            Page <xsl:value-of select="ceiling(postion div 20)"/> of <xsl:value-of select="ceiling($max div 20)"/>
          </p>
        </xsl:when>
        <xsl:otherwise>
          <p style="text-align: right">
            Page <xsl:value-of select="round(postion div 20)"/> of <xsl:value-of select="round($max div 20)"/>
          </p>
        </xsl:otherwise>
      </xsl:choose>
      <p style="page-break-before: always;" />
      <xsl:apply-templates mode="second-page-heading" select="../../."/>
    </xsl:if>
    <xsl:for-each select="lrs/lr">
      <table class="visible_table" style="width:190%;">
        <tr style="font-size:7.5px;" keep-together.within-page="always">
          <td style="width:15px;  word-break: break-all;"></td>
          <td style="width:50px;  word-break: break-all;"></td>
          <td style="width:65px"><font style="font-size: 7.5px;"><xsl:value-of select="$consignor"/></font></td>
          <td style="width:80px;  word-break: break-all;"><xsl:value-of select='number'/></td>
          <td style="width:60px;  word-break: break-all;"><xsl:value-of select="created-at" /></td>
          <td style="width:60px;  word-break: break-all;"><xsl:value-of select='product-invoice-number'/></td>
          <td style="width:60px;  word-break: break-all; text-align: center;"></td>
          <td style="width:60px;  word-break: break-all;"><xsl:value-of select='vehicle-number'/></td>
          <td style="width:60px;  word-break: break-all;"></td>
          <td style="width:80px;  word-break: break-all;"><xsl:value-of select='consignor-city'/></td>
          <td style="width:80px;  word-break: break-all;"><xsl:value-of select='consignee-city'/></td>
          <td style="width:80px;  word-break: break-all;"><font style="font-size: 7.5px;"><xsl:value-of select='consignee-company-name'/></font></td>
          <td style="width:65px"><font style="font-size: 7.5px;"><xsl:value-of select="substring-before(product-name,':')" /></font></td>
          <td style="width:60px;  word-break: break-all;"><xsl:value-of select='service-option'/></td>
          <td style="width:15px;  word-break: break-all; text-align: right;"><xsl:value-of select='number-of-packages'/></td>
          <td style="width:40px; word-break: break-all; text-align: right;"><xsl:value-of select="format-number(weight-in-kgs, '#0.00')"/></td>
          <td style="text-align: right; width:50px;  word-break: break-all;">
            <xsl:choose>
              <xsl:when test="rating-rule-freight-charge = 0">
                <xsl:variable name="billable-weight" select="rating-rule-higher-unit-limit"/>
                <xsl:value-of select="translate(number(format-number($billable-weight, '#0.00')), 'aN', '0')"/>
              </xsl:when>
              <xsl:otherwise>

                <xsl:choose>
                  <xsl:when test="$freight-charge &gt; rating-rule-min-charge">
                    <xsl:variable name="billable-weight" select="$freight-charge div rating-rule-freight-charge"/>
                    <xsl:value-of select="translate(number(format-number($billable-weight, '#0.00')), 'aN', '0')"/>
                  </xsl:when>
                  <xsl:otherwise>
                    <xsl:variable name="billable-weight" select="rating-rule-min-charge div rating-rule-freight-charge"/>
                    <xsl:value-of select="translate(number(format-number($billable-weight, '#0.00')), 'aN', '0')"/>
                  </xsl:otherwise>
                </xsl:choose>

              </xsl:otherwise>
            </xsl:choose>
          </td>
    <xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform" xmlns:msxsl="urn:schemas-microsoft-com:xslt" xmlns:ext="http://exslt.org/common">
    <xsl:output method="html"/>

    <xsl:variable name="maxtrip">
      <xsl:for-each select="/invoice/transport-orders/transport-order/lrs/lr/*[starts-with(local-name(), 'postion')]">
        <xsl:sort select="." data-type="number" order="descending"/>
        <xsl:if test="position() = 1">
          <xsl:value-of select="."/>
        </xsl:if>
      </xsl:for-each>
    </xsl:variable>

    <xsl:variable name="maxlrs">
      <xsl:for-each select="/invoice/transport-orders/transport-order/*[starts-with(local-name(), 'postion')]">
        <xsl:sort select="." data-type="number" order="descending"/>
        <xsl:if test="position() = 1">
          <xsl:value-of select="."/>
        </xsl:if>
      </xsl:for-each>
    </xsl:variable>

    <xsl:variable name="max">
      <xsl:choose>
        <xsl:when test="$maxtrip != ''">
          <xsl:value-of select="$maxtrip"/>
        </xsl:when>
        <xsl:otherwise>
          <xsl:value-of select="$maxlrs"/>
        </xsl:otherwise>
      </xsl:choose>
    </xsl:variable>

    <xsl:template match="/invoice">
      <xsl:apply-templates mode="first-page" select=".">
        <xsl:with-param name="invoicename" select='"Original for Recipient"'/>
      </xsl:apply-templates>
      <div class="clear"></div>
      <p style="page-break-before: always;"/>
      <xsl:apply-templates mode="first-page" select=".">
        <xsl:with-param name="invoicename" select='"Duplicate for Supplier"'/>
      </xsl:apply-templates>
      <div class="clear"></div>

      <xsl:variable name="customername" select="customer-name" />
      
      <!-- <p style="page-break-before: always;" /> -->
      <xsl:variable name="total-freight-charges" select="sum(transport-orders/transport-order/charges/freight-charge)"/>
      <xsl:variable name="total-loading-charges" select="sum(transport-orders/transport-order/charges/loading-charge)"/>
      <xsl:variable name="total-lr-charges" select="sum(transport-orders/transport-order/charges/lr-charge)"/>
      <!--<xsl:variable name="totalcharge" select="sum(transport-orders/transport-order/total-charge)"/>-->
      <xsl:variable name="totalcharge" select="(*/../total-charge)"/>
      <xsl:variable name="chargableweightinkgs" select="sum(transport-orders/transport-order/chargable-weight-in-kgs)" />

      <div class="chapter">
        <xsl:apply-templates mode="second-page-heading" select="."/>
        <xsl:for-each select="transport-orders/transport-order">
          
          <xsl:apply-templates mode="second-page-details" select=".">
            <xsl:with-param name="pos" select="position()"/>
            <xsl:with-param name="consignor" select="$customername"/>
          </xsl:apply-templates>
          <xsl:if test= "position() = last()">
            <table class="visible_table" style="width:190%">
              <tr style="font-size:7.5px;">
                <!--<td colspan = "14" style="text-align:right; width: 400px;  word-break: break-all;">-->
                <td style="text-align:right; word-break: break-all;"><b>Total</b></td>
                <td style="text-align:right; width:49px;  word-break: break-all;">
                   <b><xsl:value-of select='format-number($chargableweightinkgs, "0.00")'/></b>
                </td>
                <xsl:for-each select="../../charges">

                  <xsl:for-each select="*">
                    <xsl:if test="is-tax-line = 'false'">
                      <td style="text-align:right; width:59px;  word-break: break-all;">
                        <b><xsl:value-of select="format-number(translate(number(amount), 'aN', '0'), '##,##0.00')"/></b>
                      </td>
                    </xsl:if>
                  </xsl:for-each>

                </xsl:for-each>

                <td style="text-align:right; width:60px;  word-break: break-all;">
                  <b><xsl:value-of select='format-number($totalcharge, "##,##0.00")'/></b>
                </td>
              </tr>
            </table>
          </xsl:if>
          
          <xsl:if test= "position() = last()">
            <p style="text-align: right"></p>
          </xsl:if>
        </xsl:for-each>
      </div>
     <!--  <style>

        @media print{@page {size: landscape}}
        .first
          { 
            width: 100%;
            height: 820px;
            padding: 80px 70px 70px 100px;
            -webkit-transform: rotate(-90deg);
            -moz-transform:rotate(-90deg);
            filter:progid:DXImageTransform.Microsoft.BasicImage(rotation=3);
          }
      </style> -->
    </xsl:template>

      <!--"first-page"-->
      <xsl:template match="*" mode="first-page" >
        <xsl:param name="invoicename"/>
        <xsl:variable name="total-freight-charges" select="sum(transport-orders/transport-order/charges/freight-charge)"/>
        <xsl:variable name="totalcharge" select="*/../total-charge"/>
        <xsl:variable name="chargableweightinkgs" select="sum(transport-orders/transport-order/chargable-weight-in-kgs)" />
        <div class="header">
          <div class="first">
            <table class="invisible_table" style="width:150%;">
              <tr>
                <td style="width:20%; float: left; margin-left: 80px;"><center><img src = "{logo}" width="200px" height="75px"></img></center></td>
                <td style="vertical-align: bottom; font-size: 20px; width:55%;"></td>
                <td style="width:35%;">
                  <span style="text-align: justify;-moz-text-align-last: center; text-align-last: right;">
                    <xsl:value-of select="vendor-address-code"/><br />
                    <xsl:value-of select="vendor-address-line1"/>&#160;
                    <xsl:value-of select="vendor-address-line2"/>&#160;
                    <xsl:value-of select="vendor-address-line3"/>&#160;
                    <xsl:value-of select="vendor-city-name"/>&#160;
                    <xsl:value-of select="vendor-pin"/><br />
                    State: <u><xsl:value-of select="vendor-state"/></u>&#160;State Code: <u><xsl:value-of select="vendor-state-code"/></u> 
                  </span>
                </td>
                <td style="vertical-align: middle; width:40%;"></td>
              </tr>
              <tr><td colspan="4"><hr style="border-top:;width: 85%;"/></td></tr>
              <tr><td colspan="4" style="float: left;"><xsl:value-of select="$invoicename"/></td></tr>
              <tr>
                <td style="width:20%; float: left"></td>
                <td style="vertical-align: bottom; font-size: 20px;"><center><b>TAX INVOICE</b></center></td>
                <td style="width:22%;"></td>
                <td style="vertical-align: middle; width:40%;"></td>
              </tr>
            </table>
          </div>
          <div class="primary" style="width: 100mm;">
            <table class="invisible_table">
              <!--<tr><td>To,</td></tr>-->
              <tr><td><u><xsl:value-of select="customer-name"/></u></td></tr>
              <tr><td><u><xsl:value-of select="customer-address-line1"/></u></td></tr>
              <tr><td><u><xsl:value-of select="customer-address-line2"/></u></td></tr>
              <tr><td><u><xsl:value-of select="customer-city-name"/></u> - <xsl:value-of select="customer-pin"/></td></tr>
              <tr><td>State: <xsl:value-of select="customer-state"/>  State Code: <xsl:value-of select="customer-state-code"/></td></tr>
            </table>
          </div>
          <div class="clear"></div>
          <div class="primary" style="width: 90%">
            <table class="invisible_table">
              <tr><td><b>Customer PAN No :</b></td><td><xsl:value-of select='customer-tin'/></td></tr>
              <tr><td><b>Customer GSTIN :</b></td><td><xsl:value-of select='customer-gst-number'/></td></tr>
              <tr><td><b>Place of Supply (City, State) :</b></td><td><xsl:value-of select='customer-city-name'/></td></tr>
              <tr><td><b>Address of Delivery (City, State) :</b></td><td><xsl:value-of select='customer-city-name'/></td></tr>
        <tr><td><b>GST payable under reverse charge :</b></td><td>No</td></tr>
          <!--<td><xsl:value-of select='gst-payable-under-reverse-charge'/></td></tr>-->
              <tr><td><b>IRN number :</b></td><td><xsl:value-of select='additional-ref/irn_number'/></td></tr>
            </table>
          </div>
          <div class="clear"></div>
        <table class="invisible_table">
          <tr><td colspan="3"></td></tr>
          <tr>
            <td><xsl:value-of select='additional-notes-1'/></td>
            <td><xsl:value-of select='additional-notes-2'/></td>
            <td><xsl:value-of select='additional-notes-3'/></td>
          </tr>
        </table>
        <div class="clear"></div>
        <hr style="border-top:;width: 85%;"/>
        <div class="primary" style="width:75mm !important; font-size: 11px;">
          <table class="invisible_table">
            <!-- <tr>Dupli -->
            <tr>
              <td><b>Invoice # : </b></td>
              <xsl:choose>
                <xsl:when test="number != ''">
                  <td><xsl:value-of select='number'/></td>
                </xsl:when>
                <xsl:otherwise>
                  <td><xsl:value-of select='id'/></td>
                </xsl:otherwise>
              </xsl:choose>
            </tr>
            <tr>
              <td><b>Invoice Date :</b></td>
              <td><xsl:value-of select='invoice-date'/></td>
            </tr>
          </table>
        </div>
          <div class="secondary" style="width:94mm !important; font-size: 11px;">
            <table class="invisible_table">
              <tr><td><b>PAN No :</b></td><td><xsl:value-of select='tin'/></td></tr>
              <tr><td><b>GSTIN :</b></td><td><xsl:value-of select='vendor-gst-number'/></td></tr>
              <tr><td><b>CIN No :</b></td><td><xsl:value-of select='cst-number'/></td></tr>
              <tr><td><b>Nature of Services :</b></td><td><b><xsl:value-of select='contract-service-description'/></b></td></tr>
              <tr><td><b>HSN :</b></td><td><xsl:value-of select='contract-service-code'/> <!--- <xsl:value-of select='contract-service-description'/>--></td></tr>
            </table>
          </div>
          <div class="clear"></div>
                
          <table class="visible_table" style="width: 90%;">
            <tr>
              <td><center>SR. No.</center></td>
              <td style="width:70%;"><center>Description</center></td>
              <td><center>Rate</center></td>
              <td><center>Total Amount</center></td>
            </tr>

            <xsl:variable name="invoice" select="/invoice"/>
            <xsl:variable name="sortedcopy">
              <xsl:for-each select="charges">
                <xsl:sort select="is-tax-line"/>
                <xsl:copy-of select="current()"/>
              </xsl:for-each>
            </xsl:variable>
            <xsl:variable name="sorted_to" select="ext:node-set($sortedcopy)" />
            
            <!--<xsl:for-each select="charges">-->
            <xsl:for-each select="$sorted_to/charges">
              <xsl:for-each select="*">
                <xsl:sort select="is-tax-line"/>
                <tr>
                  <td><xsl:value-of select='position()'/></td>
                  <td>
                    <b>                  
                      <xsl:choose>
                        <xsl:when test= "type = 'igst_tax'">IGST (Integrated Tax)</xsl:when>
                        <xsl:when test= "type = 'cgst_tax'">CGST (Central Tax)</xsl:when>
                        <xsl:when test= "type = 'sgst_tax'">SGST (State Tax)</xsl:when>
                        <xsl:when test="is-tax-line = 'false'">                      
                          <xsl:choose>
                            <xsl:when test= "display-name = 'Freight charge'">Freight Charges as per Annexure</xsl:when>
                            <xsl:when test= "display-name != 'Freight charge'"><xsl:value-of select='display-name'/></xsl:when>
                          </xsl:choose>
                        </xsl:when>
                      </xsl:choose>
                    </b>
                  </td>
                  <td style="text-align:right;">
                    <xsl:if test="is-tax-line = 'true'">
                      <xsl:choose>
                        <!--<xsl:when test= "type = 'igst_tax'"><xsl:value-of select='../../igst-percentage'/>%</xsl:when>
                        <xsl:when test= "type = 'cgst_tax'"><xsl:value-of select='../../cgst-percentage'/>%</xsl:when>
                        <xsl:when test= "type = 'sgst_tax'"><xsl:value-of select='../../cgst-percentage'/>%</xsl:when>-->                    
                        <xsl:when test= "type = 'igst_tax'"><xsl:value-of select='$invoice/igst-percentage'/>%</xsl:when>
                        <xsl:when test= "type = 'cgst_tax'"><xsl:value-of select='$invoice/cgst-percentage'/>%</xsl:when>
                        <xsl:when test= "type = 'sgst_tax'"><xsl:value-of select='$invoice/cgst-percentage'/>%</xsl:when>
                      </xsl:choose>
                    </xsl:if>
                  </td>
                  <td style="text-align:right;"><xsl:value-of select='format-number(amount, "##,##0.00")'/></td>
                </tr>            
              </xsl:for-each>
            </xsl:for-each>
            <tr>
              <td></td>
              <td><b>Total</b></td>
              <td></td>
              <td style="text-align:right;"><strong><xsl:value-of select='format-number(*/../total-charge, "##,##0.00")'/></strong></td>
            </tr>
            <xsl:if test="../show-advance-paid = 'true'">
              <tr>
                <td></td>
                <td><strong>Advance Paid</strong></td>
                <td></td>
                <td class="amount" style="text-align:right;"><strong><xsl:value-of select='format-number(../total-advance-paid, "##,##0.00")'/></strong></td>
              </tr>
              <tr>
                <td></td>
                <td><strong>Balance Payable</strong></td>
                <td></td>
                <td class="amount" style="text-align:right;"><strong><xsl:value-of select='format-number(../total-balance-payable, "##,##0.00")'/></strong></td>
              </tr>
            </xsl:if>          
          </table>
          <br/>
          <div class="clear"></div>
          <b class="total-charges">Rupees : </b><u class="total-charges"><xsl:value-of select='total-charge-in-words'/></u><br/><br/>
            <b class="total-charges">Terms and Conditions :</b><br/>
            <p class ="terms-condition-content">
              1. All Payments by cheques / drafts in favor of "<xsl:value-of select="vendor-name"/>” should be crossed to payees account.<br/>
              2. No Claims and / or discrepancy if any shall be considered unless brought to the notice of the company in writing within 3 days of the receipt of the bill.<br/>
              3. Dispute if any shall be subjected to the jurisdiction of Mumbai Courts only.
            </p>

              <style>
                /* CSS styles */
                .declaration-content {
                  font-size: 9.4pt;
                }

                .declaration{
                  font-size: 9.4pt;
                }

                .head-offc-address{
                  font-size: 9pt;
                }

                .terms-condition-content{
                  font-size: 7.4pt;
                  width: 92%;
                }

                .total-charges{
                  font-size: 7.4pt;
                }

                @page landscape{
                  size: a4 landscape;
                }

                @media print {

                  .header {
                    <!-- padding: 30px; -->
                  }

                  .chapter{
                    page: landscape;
                    width: 80%;
                    height: 820px;
                    padding: 80px 70px 70px 100px;
                  }  
                }

              </style>
              <p class="declaration-content">
                <br/>
                <b style="text-align:right; font-size: 7.4pt;"> Declaration :</b>
                <p class="declaration">'I/We hereby declare that though our aggregate turnover in any preceding financial year from 2017-18 onwards is more than the aggregate turnover notified under sub-rule (4) of rule 48, we are not required to prepare an invoice in terms of the provisions of the said sub-rule'.
                </p>
                <p class="declaration">'I/we have taken registration under the CGST Act 2017 and have exercised the option to pay tax on services of Goods Transport Agency in relation to transport of goods supplied by us during the Financial year <xsl:value-of select='invoice-date-fin-year'/> under forward charge'
                </p>
                <br/>
                <br/>
                <p class="declaration">For <b><xsl:value-of select="vendor-name"/>.</b><br/><br/><br/><br/><br/>
                (Authorised Signatory)<br/><br/></p>
                <p class="head-offc-address">
                  <b>Head Office address : </b><xsl:value-of select="service-provider-address-text"/><br/>
                  <b>Regd office address : </b>Mahindra Logistics Ltd, Mahindra  Towers, P.K.Kurne Chowk, Worli, Mumbai-400018.
                </p>
              </p>

          <div class="clear"></div>
        </div>
      </xsl:template>

      <xsl:variable name="invoiceid">
        <xsl:choose>
          <xsl:when test="invoice/number != ''">
            <xsl:value-of select='invoice/number'/>
          </xsl:when>
          <xsl:otherwise>
            <xsl:value-of select='invoice/id'/>
          </xsl:otherwise>
        </xsl:choose>
      </xsl:variable>

      <xsl:variable name="invoicedate">
        <xsl:value-of select="invoice/invoice-date" />
      </xsl:variable>

      <xsl:template match="*" mode="second-page-heading" >
        <table class="invisible_table" style="width:191%;">
          <tr>
            <td style="vertical-align: top;width:100%;">
              <center>
                <b>ANNEXURE</b>
              </center>
            </td>
          </tr>
        </table>
        <table class="invisible_table" style="width:181%;">
          <tr>
            <td style="width:80px;"><b>Invoice # : </b></td>
            <td style="width:250px;"><xsl:value-of select='$invoiceid'/></td>
            <!--<xsl:choose>
            <xsl:when test="number != ''">
              <td><xsl:value-of select='number'/></td>
            </xsl:when>
            <xsl:otherwise>
              <td><xsl:value-of select='id'/></td>
            </xsl:otherwise>
          </xsl:choose>-->
            <td style="width:60%;"></td>
            <td style="width:120px;"><b>Invoice Date :</b></td>
            <td style="width:100px;"><xsl:value-of select='$invoicedate'/></td>
          </tr>
        </table>
        <br/>
        <table class="visible_table" style="width:190%;">
          <tr style="font-size:7.5px;">
            <td style="width:15px;  word-break: break-all;"><b>Sr. No</b></td>
            <td style="width:50px;  word-break: break-all;"><b>GCN#</b></td>
            <td style="width:65px;  word-break: break-all;"><b>Name of Consignor</b></td>
            <td style="width:80px;  word-break: break-all;"><b>Lr#/VHC#</b></td>
            <td style="width:60px;  word-break: break-all;"><b>Trip No</b></td>
            <td style="width:60px;  word-break: break-all;"><b>Moment Type</b></td>
            <td style="width:60px;  word-break: break-all;"><b>Location Type</b></td>
            <td style="width:60px;  word-break: break-all;"><b>Booking Date</b></td>
            <td style="width:60px;  word-break: break-all;"><b>Product Invoice No</b></td>
            <td style="width:60px;  word-break: break-all;"><b>Delivery Date</b></td>
            <td style="width:60px;  word-break: break-all;"><b>Vehicle Registration Number</b></td>
            <td style="width:60px;  word-break: break-all;"><b>Vehicle Type</b></td>
            <td style="width:80px;  word-break: break-all;"><b>Place of <br />Orgin</b></td>
            <td style="width:80px;  word-break: break-all;"><b>Place of <br />Destination</b></td>
            <td style="width:80px;  word-break: break-all;"><b>Name of Consignee</b></td>
            <td style="width:65px;  word-break: break-all;"><b>Details of good <br />transported</b></td>
            <td style="width:60px;  word-break: break-all;"><b>Service Option</b></td>
            <td style="width:15px;  word-break: break-all;"><b>PCS</b></td>
            <td style="width:40px;  word-break: break-all;"><b>Weight (KGS)</b></td>
            <td style="width:50px;  word-break: break-all;"><b>Billable Weight (KGS)</b></td>
            <xsl:for-each select="charges">
              <xsl:for-each select="*">
                <xsl:if test="is-tax-line = 'false'">
                  <td style="width:60px; word-break: break-all;"><b><xsl:value-of select='display-name'/></b></td>
                </xsl:if>
              </xsl:for-each>
            </xsl:for-each>
            <td style="width:60px;  word-break: break-all;"><b>Total Charges</b></td>
          </tr>
        </table>
      </xsl:template>

      <xsl:template match="*" mode="second-page-details" >
        <xsl:param name="pos"/>
        <xsl:param name="consignor"/>
        <xsl:variable name="freight-charge" select="translate(number(charges/freight-charge), 'aN', '0')"/>
        <xsl:variable name="loading-charge" select="translate(number(charges/loading-charge), 'aN', '0')"/>
        <xsl:variable name="lr-charge" select="translate(number(charges/lr-charge), 'aN', '0')"/>
        <xsl:variable name="totalcharge" select="translate(number(total-charge), 'aN', '0')"/>
        <!--<xsl:variable name="total-weight" select="sum(lrs/lr/weight-in-tonnes)"/>-->
        <xsl:variable name="total-weight" select="sum(lrs/lr/weight-in-kgs)"/>
        
        <table class="visible_table" style="width:190%;">
          <tr keep-together.within-page="always" style="font-size:7.5px;">
            <td style="width:15px;  word-break: break-all;"><xsl:value-of select="$pos"/></td>
            <td style="width:50px;  word-break: break-all;">
              <xsl:choose>
                <xsl:when test="type = 'AttachedVehicleOrder'">
                  <xsl:choose>
                    <xsl:when test="number != ''">
                      <xsl:value-of select='number'/>
                    </xsl:when>
                    <xsl:otherwise>
                      <xsl:value-of select='id'/>
                    </xsl:otherwise>
                  </xsl:choose>
                </xsl:when>
                <xsl:otherwise>
                  <xsl:value-of select='trip-number'/>
                </xsl:otherwise>
              </xsl:choose>
            </td>
            <td style="width:65px"><font style="font-size: 7.5px;"><xsl:value-of select="consignor-company-name"/></font></td>
            <td style="width:80px;  word-break: break-all;">
              <xsl:if test= "type != 'TripOrder' and type != 'AttachedVehicleOrder'">
                <xsl:value-of select='number'/>
              </xsl:if>
            </td>
            <td style="width:60px;  word-break: break-all;"><xsl:value-of select="lr-trip-number" /></td>
            <td style="width:60px;  word-break: break-all;"><xsl:value-of select="lr-moment-type" /></td>
            <td style="width:60px;  word-break: break-all;"><xsl:value-of select="lr-location-typ" /></td>
            <td style="width:60px;  word-break: break-all;"><xsl:value-of select="ready-for-pickup-at" /></td>
            <td style="width:60px;  word-break: break-all;"><xsl:value-of select='product-invoice-number'/></td>
            <td style="width:60px;  word-break: break-all;"><xsl:value-of select="delivered-at" /></td>
            <td style="width:60px;  word-break: break-all;"><xsl:value-of select='vehicle-number'/></td>
            <td style="width:60px;  word-break: break-all;"><xsl:value-of select='truck-type'/></td>
            <td style="width:80px;  word-break: break-all;"><xsl:value-of select='consignor-city'/></td>
            <td style="width:80px;  word-break: break-all;"><xsl:value-of select='consignee-city'/></td>
            <td style="width:80px;  word-break: break-all;"><font style="font-size: 7.5px;"><xsl:value-of select='consignee-company-name'/></font></td>
            <td style="width:65px"><font style="font-size: 7.5px;"><xsl:value-of select="substring-before(product-name,':')" /></font></td>
            <td style="width:60px;  word-break: break-all;"><xsl:value-of select='service-option'/></td>
            <td style="text-align: right; width:15px;  word-break: break-all;"><xsl:value-of select='number-of-packages'/></td>
            <td style="text-align: right; width:40px;  word-break: break-all;">
              <xsl:choose>
                <xsl:when test= "$total-weight != 0">
                  <xsl:value-of select="format-number($total-weight, '#0')"/>
                </xsl:when>
                <xsl:otherwise>
                  <xsl:value-of select="format-number(weight-in-kgs, '#0')"/>
                </xsl:otherwise>
              </xsl:choose>
            </td>
            <td style="text-align: right; width:50px;  word-break: break-all;">
              <xsl:choose>
                <xsl:when test="rating-rule-freight-charge = 0">
                  <xsl:variable name="billable-weight" select="rating-rule-higher-unit-limit"/>
                  <xsl:value-of select="translate(number(format-number($billable-weight, '#0.00')), 'aN', '0')"/>
                </xsl:when>
                <xsl:otherwise>

                  <xsl:choose>
                    <xsl:when test="$freight-charge &gt; rating-rule-min-charge">
                      <xsl:variable name="billable-weight" select="$freight-charge div rating-rule-freight-charge"/>
                      <xsl:value-of select="translate(number(format-number($billable-weight, '#0.00')), 'aN', '0')"/>
                    </xsl:when>
                    <xsl:otherwise>
                      <xsl:variable name="billable-weight" select="rating-rule-min-charge div rating-rule-freight-charge"/>
                      <xsl:value-of select="translate(number(format-number($billable-weight, '#0.00')), 'aN', '0')"/>
                    </xsl:otherwise>
                  </xsl:choose>

                </xsl:otherwise>
              </xsl:choose>
            </td>

            <xsl:for-each select="../../charges">
              <xsl:for-each select="*">
                <xsl:variable name="nodename" select="name()"/>
                <xsl:variable name="istaxline" select="is-tax-line"/>

                <xsl:if test="$istaxline = 'false'">
                  <td style="text-align: right; width:60px;  word-break: break-all;">

                    <xsl:for-each select="../../transport-orders/transport-order[$pos]/charges/*">
                      <xsl:variable name="current_nodename" select="name()"/>
                      
                      <xsl:if test="$current_nodename = $nodename">
                        <xsl:variable name="amt" select="."/>
                        <xsl:value-of select="format-number(translate(number($amt), 'aN', '0'), '##,##0.00')"/>
                      </xsl:if>

                      <xsl:for-each select="*">
                        <xsl:variable name="notes_nodename" select="name()"/>

                        <xsl:if test="$notes_nodename = $nodename">
                          <xsl:variable name="note" select="."/>
                          <xsl:if test="$note != ''">
                            <br />(<xsl:value-of select="."/>)
                          </xsl:if>
                        </xsl:if>
                      </xsl:for-each>
                      
                    </xsl:for-each>
                  </td>
                </xsl:if>
              </xsl:for-each>
            </xsl:for-each>

            <td style="text-align: right; width:60px;  word-break: break-all;"><xsl:value-of select="format-number($totalcharge, '#0.00')" /></td>
          </tr>
        </table>

        <xsl:if test= "postion mod 20 = 0">
          <xsl:choose>
            <xsl:when test= "$max mod 20 &lt; 10">
              <p style="text-align: right">
                Page <xsl:value-of select="ceiling(postion div 20)"/> of <xsl:value-of select="ceiling($max div 20)"/>
              </p>
            </xsl:when>
            <xsl:otherwise>
              <p style="text-align: right">
                Page <xsl:value-of select="round(postion div 20)"/> of <xsl:value-of select="round($max div 20)"/>
              </p>
            </xsl:otherwise>
          </xsl:choose>
          <p style="page-break-before: always;" />
          <xsl:apply-templates mode="second-page-heading" select="../../."/>
        </xsl:if>
        <xsl:for-each select="lrs/lr">
          <table class="visible_table" style="width:190%;">
            <tr style="font-size:7.5px;" keep-together.within-page="always">
              <td style="width:15px;  word-break: break-all;"></td>
              <td style="width:50px;  word-break: break-all;"></td>
              <td style="width:65px"><font style="font-size: 7.5px;"><xsl:value-of select="$consignor"/></font></td>
              <td style="width:80px;  word-break: break-all;"><xsl:value-of select='number'/></td>
              <td style="width:60px;  word-break: break-all;"><xsl:value-of select="created-at" /></td>
              <td style="width:60px;  word-break: break-all;"><xsl:value-of select='product-invoice-number'/></td>
              <td style="width:60px;  word-break: break-all; text-align: center;"></td>
              <td style="width:60px;  word-break: break-all;"><xsl:value-of select='vehicle-number'/></td>
              <td style="width:60px;  word-break: break-all;"></td>
              <td style="width:80px;  word-break: break-all;"><xsl:value-of select='consignor-city'/></td>
              <td style="width:80px;  word-break: break-all;"><xsl:value-of select='consignee-city'/></td>
              <td style="width:80px;  word-break: break-all;"><font style="font-size: 7.5px;"><xsl:value-of select='consignee-company-name'/></font></td>
              <td style="width:65px"><font style="font-size: 7.5px;"><xsl:value-of select="substring-before(product-name,':')" /></font></td>
              <td style="width:60px;  word-break: break-all;"><xsl:value-of select='service-option'/></td>
              <td style="width:15px;  word-break: break-all; text-align: right;"><xsl:value-of select='number-of-packages'/></td>
              <td style="width:40px; word-break: break-all; text-align: right;"><xsl:value-of select="format-number(weight-in-kgs, '#0.00')"/></td>
              <td style="text-align: right; width:50px;  word-break: break-all;">
                <xsl:choose>
                  <xsl:when test="rating-rule-freight-charge = 0">
                    <xsl:variable name="billable-weight" select="rating-rule-higher-unit-limit"/>
                    <xsl:value-of select="translate(number(format-number($billable-weight, '#0.00')), 'aN', '0')"/>
                  </xsl:when>
                  <xsl:otherwise>

                    <xsl:choose>
                      <xsl:when test="$freight-charge &gt; rating-rule-min-charge">
                        <xsl:variable name="billable-weight" select="$freight-charge div rating-rule-freight-charge"/>
                        <xsl:value-of select="translate(number(format-number($billable-weight, '#0.00')), 'aN', '0')"/>
                      </xsl:when>
                      <xsl:otherwise>
                        <xsl:variable name="billable-weight" select="rating-rule-min-charge div rating-rule-freight-charge"/>
                        <xsl:value-of select="translate(number(format-number($billable-weight, '#0.00')), 'aN', '0')"/>
                      </xsl:otherwise>
                    </xsl:choose>

                  </xsl:otherwise>
                </xsl:choose>
              </td>

              <xsl:for-each select="../../../../charges">
                <xsl:for-each select="*">
                  <xsl:if test="is-tax-line = 'false'">
                    <td style="width:60px;  word-break: break-all; text-align: center;"></td>
                  </xsl:if>
                </xsl:for-each>
              </xsl:for-each>
              <td style="width:60px;  word-break: break-all; text-align: center;"></td>
            </tr>
          </table>

          <xsl:if test= "postion mod 20 = 0">
            <xsl:choose>
              <xsl:when test= "$max mod 20 &lt; 10">
                <p style="text-align: right">
                  Page <xsl:value-of select="ceiling(postion div 20)"/> of <xsl:value-of select="ceiling($max div 20)"/>
                </p>
              </xsl:when>
              <xsl:otherwise>
                <p style="text-align: right">
                  Page <xsl:value-of select="round(postion div 20)"/> of <xsl:value-of select="round($max div 20)"/>
                </p>
              </xsl:otherwise>
            </xsl:choose>

            <p style="page-break-before: always;" />
            <xsl:apply-templates mode="second-page-heading" select="../../../../."/>
          </xsl:if>
        </xsl:for-each>
      </xsl:template>
      </xsl:stylesheet>

      <xsl:for-each select="../../../../charges">
        <xsl:for-each select="*">
          <xsl:if test="is-tax-line = 'false'">
            <td style="width:60px;  word-break: break-all; text-align: center;"></td>
          </xsl:if>
        </xsl:for-each>
      </xsl:for-each>
        <td style="width:60px;  word-break: break-all; text-align: center;"></td>
        </tr>
      </table>

      <xsl:if test= "postion mod 20 = 0">
        <xsl:choose>
          <xsl:when test= "$max mod 20 &lt; 10">
            <p style="text-align: right">
              Page <xsl:value-of select="ceiling(postion div 20)"/> of <xsl:value-of select="ceiling($max div 20)"/>
            </p>
          </xsl:when>
          <xsl:otherwise>
            <p style="text-align: right">
              Page <xsl:value-of select="round(postion div 20)"/> of <xsl:value-of select="round($max div 20)"/>
            </p>
          </xsl:otherwise>
        </xsl:choose>

        <p style="page-break-before: always;" />
        <xsl:apply-templates mode="second-page-heading" select="../../../../."/>
      </xsl:if>
    </xsl:for-each>
  </xsl:template>
</xsl:stylesheet>


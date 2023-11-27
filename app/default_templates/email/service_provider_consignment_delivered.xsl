<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
  <xsl:output method="html"/>
  <xsl:template match="/eventable">
    <html>
      <head>
        <style type="text/css">
          html, body
          {
            font-family: Arial, sans-serif;
            font-size: 11.0pt;
            color: #585B5C;
          }
          .table, td, th 
          {
            font-family: Arial, sans-serif;
            font-size: 10.0pt;
          }
          .tableBorder {
            border: 1px solid #A3A3A3;
            border-top: 1px;
            -webkit-border-radius: 5px;
            -moz-border-radius: 5px;
            border-radius: 5px;
            -moz-box-shadow: rgba(0, 0, 0, 0.25) 0 0 2px;
            -webkit-box-shadow: rgba(0, 0, 0, 0.25) 0 0 2px;
            box-shadow: rgba(0, 0, 0, 0.25) 0 0 2px;
            color: #444;
            overflow: hidden;
          }
          .tdBorder 
          {
            border: 1px solid #C1C1C1;
            padding-left: 30px;
            padding-right: 30px;
          }
          .thHeader
          {
            background-color: #C1C1C1;
          }
          .disclaimerHeader
          {
            font-size: 10.0pt;
            font-weight: bold;
            color: #585B5C;
            text-decoration: underline;
          }
          .disclaimer
          {
            font-size: 10.0pt;
            color: #6D6F70;
            font-style:italic;
          }
        </style>
      </head>
      <body>
        <img style="width:130px" src="{service-provider-logo}"/>
        <p><strong>Dear Customer,</strong></p>
        <p>We are pleased to inform you of the following delivery details of your order.</p>
        <p><u><strong>Consignment Information</strong></u>
          <table>
            <tr>
              <td>Invoice Number</td>
              <td><b>:- <xsl:value-of select="invoice-number"/></b></td>
              <td style="width:10px"/>
              <td>LR Number</td>
              <td><b>:- <xsl:value-of select="number"/></b></td>
            </tr>
            <tr>
              <td>Origin Location</td>
              <td><b>:- <xsl:value-of select="consignor-city"/></b></td>
              <td style="width:10px"/>
              <td>Destination Location</td>
              <td><b>:- <xsl:value-of select="consignee-city"/></b></td>
            </tr>
            <xsl:if test="is-full-load = 'true'">
              <tr>
                <td>Trailer Type</td>
                <td><b>:- <xsl:value-of select="truck-category-name"/></b></td>
                <td style="width:10px"/>
                <td>Trailer No</td>
                <td><b>:- <xsl:value-of select="pickup-vehicle-number"/></b></td>
              </tr>
            </xsl:if>
            <tr>
              <td>Dispatch Date</td>
              <td><b>:- <xsl:value-of select="dispatch-date"/></b></td>
              <td style="width:10px"/>
              <td>ETA</td>
              <td><b>:- <xsl:value-of select="current-eta"/></b></td>
            </tr>
            <tr>
              <td>Delivery Date</td>
              <td><b>:- <xsl:value-of select="delivered-at"/></b></td>
              <td style="width:10px"/>
              <td>Delivered to contact name</td>
              <td><b>:- <xsl:value-of select="delivered-to-contact-name"/></b></td>
            </tr>
          </table>
        </p>
        <p>
          <span>
            Pod<b>:- <xsl:value-of select="pod-image-url"/></b>
          </span>
        </p>
        <p>
          <table class="tableBorder" cellpadding="5" cellspacing="0" border="0">
            <tr class="thHeader">
              <th class="tdBorder">ITEM</th>
              <th class="tdBorder">QTY</th>
            </tr>
            <xsl:for-each select="lr-contents/lr-content">
              <tr>
                <td class="tdBorder"><xsl:value-of select="product-name"/></td>
                <td class="tdBorder"><xsl:value-of select="units"/></td>
              </tr>
            </xsl:for-each>
          </table>
        </p>
        <p>
          <span>
            Delivery FeedBack<b>:- <xsl:value-of select="delivery-feedback-url"/></b>
          </span>
        </p>
        <span class="disclaimerHeader">Disclaimer:</span>
        <p>
          <span class="disclaimer">
            This e-mail is confidential and may also be legally privileged. If you are not the intended recipient, please notify us immediately; you should not copy, forward, disclose or use it for any purpose either partly or completely. If you have received this message in error, please delete all copies from your system and notify us immediately 
          </span>
        </p>
        <p>
          <span class="disclaimer">
            This is an auto generated mail and is being sent for information purposes only. Under no circumstances, including negligence, Any third party involved in creating, producing, delivering or managing the message, intimation, statement or report, be liable for any direct, indirect, incidental, special or consequential damages that may result from the use or inability to use such message, intimation, statement or report.
          </span>
        </p>
      </body>
    </html>
  </xsl:template>
</xsl:stylesheet>

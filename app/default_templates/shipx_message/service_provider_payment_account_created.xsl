<xsl:stylesheet version="1.0"
xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="text"/>
<xsl:template match="eventable">
Hello,

New Payment account has been created.

Details of new account are as below.

Account Name          : <xsl:value-of select="account-name"/>
Account Number        : <xsl:value-of select="account-number"/>
Account Provider Name / Bank Name : <xsl:value-of select="account-provider-name"/>
Account Provider Identifier / IFSC Code : <xsl:value-of select="account-provider-identifier"/>
Account Provider Description / Branch   : <xsl:value-of select="account-provider-description"/>
Payment Account Type  : <xsl:value-of select="payment-account-type"/>

For more details on the receipt, please check receipt online.
--
Powered by www.shipx.in

</xsl:template>
</xsl:stylesheet>

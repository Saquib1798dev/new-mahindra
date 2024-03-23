<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="html"/>
<xsl:template match="user">
<p>
Hello <xsl:value-of select="name" />,<br/><br/>

Your SMARTRACE - BEL Dealer App login has been created, kindly click on below link to download the app & track your Deliveries.<br/>

SMARTRACE APP URL: https://play.google.com/store/apps/details?id=com.shipx.consignee.MllProd<br/>

User Login: <xsl:value-of select="email" /><br/>
Password: <xsl:value-of select="password" /><br/>
<br/>

You can change your password by login in “https://mycargo360.mahindralogistics.com/”, post login you can click on <b>Account > Change Your Password > Enter old & new password > Click Change Password.</b><br/>

If you need to reset your login id password, kindly click on forgot password on the SmarTrace app with your login email id, Thereafter you should receive an auto mail with credentials over email.<br/><br/>
For any Assistance & Query on SMARTRACE APP Please feel free to call on below contacts.<br/>
MLL Level-1 Support - Ankur Raju – 9840813111<br/>
MLL Level-2 Support – Kostner Henriques -97681222320<br/>
BEL Support – Vimal Solanki - 8600165015<br/>
<br/>
Thanks & Regards,<br/>
Mahindra Logistics Limited,<br/>
Techniplex Complex, 4th Floor,<br/>
Veer Savarkar Flyover, Goregaon (W),<br/>
Mumbai 400062.
</p>
</xsl:template>
</xsl:stylesheet>

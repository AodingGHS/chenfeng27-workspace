
/home/sx/UniXNU/out/chenfeng/tree/build/xnu/ios-obj/DEVELOPMENT_ARM64_BCM2837/mach.development.bcm2837.unstripped.noctf:	file format mach-o arm64

Disassembly of section __TEXT_EXEC,__text:

fffffff0077043d8 <_bsd_init>:
fffffff0077043d8: d10483ff     	sub	sp, sp, #0x120
fffffff0077043dc: a90c6ffc     	stp	x28, x27, [sp, #0xc0]
fffffff0077043e0: a90d67fa     	stp	x26, x25, [sp, #0xd0]
fffffff0077043e4: a90e5ff8     	stp	x24, x23, [sp, #0xe0]
fffffff0077043e8: a90f57f6     	stp	x22, x21, [sp, #0xf0]
fffffff0077043ec: a9104ff4     	stp	x20, x19, [sp, #0x100]
fffffff0077043f0: a9117bfd     	stp	x29, x30, [sp, #0x110]
fffffff0077043f4: 910443fd     	add	x29, sp, #0x110
fffffff0077043f8: f81983bf     	stur	xzr, [x29, #-0x68]
fffffff0077043fc: 4f00e400     	movi.16b	v0, #0x0
fffffff007704400: ad0403e0     	stp	q0, q0, [sp, #0x80]
fffffff007704404: ad0303e0     	stp	q0, q0, [sp, #0x60]
fffffff007704408: 52800028     	mov	w8, #0x1        ; =1
fffffff00770440c: b9007fe8     	str	w8, [sp, #0x7c]
fffffff007704410: ad0203e0     	stp	q0, q0, [sp, #0x40]
fffffff007704414: 3d800fe0     	str	q0, [sp, #0x30]
fffffff007704418: 52800080     	mov	w0, #0x4        ; =4
fffffff00770441c: 97ee5d5c     	bl	0xfffffff00729b98c <_platform_stall_panic_or_spin>
fffffff007704420: 97f7a644     	bl	0xfffffff0074edd30 <_throttle_init>
fffffff007704424: d0ffce20     	adrp	x0, 0xfffffff0070ca000 <_ip6_sprintf.digits+0x68e6>
fffffff007704428: 9129c800     	add	x0, x0, #0xa72
fffffff00770442c: 97ef0101     	bl	0xfffffff0072c4830 <_printf>
fffffff007704430: 94002675     	bl	0xfffffff00770de04 <_kauth_init>
fffffff007704434: d0ffd379     	adrp	x25, 0xfffffff007172000 <_mach_trap_table+0xcc0>
fffffff007704438: 91208339     	add	x25, x25, #0x820
fffffff00770443c: f9400320     	ldr	x0, [x25]
fffffff007704440: d0ffd578     	adrp	x24, 0xfffffff0071b2000 <_sysctl__kern_entropy_health_adaptive_proportion_test_max_observation_count+0x18>
fffffff007704444: f9465f01     	ldr	x1, [x24, #0xcb8]
fffffff007704448: 97f089d2     	bl	0xfffffff007326b90 <_set_bsdtask_info>
fffffff00770444c: f9465f08     	ldr	x8, [x24, #0xcb8]
fffffff007704450: f9000908     	str	x8, [x8, #0x10]
fffffff007704454: 52800049     	mov	w9, #0x2        ; =2
fffffff007704458: 39019109     	strb	w9, [x8, #0x64]
fffffff00770445c: 52804089     	mov	w9, #0x204      ; =516
fffffff007704460: b9045509     	str	w9, [x8, #0x454]
fffffff007704464: aa0803e9     	mov	x9, x8
fffffff007704468: f8090d3f     	str	xzr, [x9, #0x90]!
fffffff00770446c: 3916e91f     	strb	wzr, [x8, #0x5ba]
fffffff007704470: f9004d09     	str	x9, [x8, #0x98]
fffffff007704474: f94043e8     	ldr	x8, [sp, #0x80]
fffffff007704478: f90017e8     	str	x8, [sp, #0x28]
fffffff00770447c: d0ffd577     	adrp	x23, 0xfffffff0071b2000 <_sysctl__kern_entropy_health_adaptive_proportion_test_max_observation_count+0x18>
fffffff007704480: f94666e1     	ldr	x1, [x23, #0xcc8]
fffffff007704484: 9100a3e0     	add	x0, sp, #0x28
fffffff007704488: 940038ce     	bl	0xfffffff0077127c0 <_kauth_cred_set>
fffffff00770448c: f94017e8     	ldr	x8, [sp, #0x28]
fffffff007704490: f90043e8     	str	x8, [sp, #0x80]
fffffff007704494: f9465f00     	ldr	x0, [x24, #0xcb8]
fffffff007704498: f9400322     	ldr	x2, [x25]
fffffff00770449c: 9101c3e1     	add	x1, sp, #0x70
fffffff0077044a0: 9100c3e3     	add	x3, sp, #0x30
fffffff0077044a4: 9401108a     	bl	0xfffffff0077486cc <_proc_ro_alloc>
fffffff0077044a8: f9465f14     	ldr	x20, [x24, #0xcb8]
fffffff0077044ac: f9000e80     	str	x0, [x20, #0x18]
fffffff0077044b0: d0ffce33     	adrp	x19, 0xfffffff0070ca000 <_ip6_sprintf.digits+0x68e6>
fffffff0077044b4: 912d0e73     	add	x19, x19, #0xb43
fffffff0077044b8: 9116f280     	add	x0, x20, #0x5bc
fffffff0077044bc: aa1303e1     	mov	x1, x19
fffffff0077044c0: 52800222     	mov	w2, #0x11       ; =17
fffffff0077044c4: 97f3c2dd     	bl	0xfffffff0073f5038 <_strlcpy>
fffffff0077044c8: 91173680     	add	x0, x20, #0x5cd
fffffff0077044cc: aa1303e1     	mov	x1, x19
fffffff0077044d0: 52800422     	mov	w2, #0x21       ; =33
fffffff0077044d4: 97f3c2d9     	bl	0xfffffff0073f5038 <_strlcpy>
fffffff0077044d8: f9465f08     	ldr	x8, [x24, #0xcb8]
fffffff0077044dc: b0001ba1     	adrp	x1, 0xfffffff007a79000 <_pfkey_stat_mutex_grp+0xc8>
fffffff0077044e0: 911ba021     	add	x1, x1, #0x6e8
fffffff0077044e4: d0ffd573     	adrp	x19, 0xfffffff0071b2000 <_sysctl__kern_entropy_health_adaptive_proportion_test_max_observation_count+0x18>
fffffff0077044e8: 91318273     	add	x19, x19, #0xc60
fffffff0077044ec: 91014100     	add	x0, x8, #0x50
fffffff0077044f0: aa1303e2     	mov	x2, x19
fffffff0077044f4: 97eeb90d     	bl	0xfffffff0072b2928 <_lck_mtx_init>
fffffff0077044f8: f9465f08     	ldr	x8, [x24, #0xcb8]
fffffff0077044fc: b0001ba1     	adrp	x1, 0xfffffff007a79000 <_pfkey_stat_mutex_grp+0xc8>
fffffff007704500: 9120c021     	add	x1, x1, #0x830
fffffff007704504: 91030100     	add	x0, x8, #0xc0
fffffff007704508: aa1303e2     	mov	x2, x19
fffffff00770450c: 97eeb907     	bl	0xfffffff0072b2928 <_lck_mtx_init>
fffffff007704510: f9465f08     	ldr	x8, [x24, #0xcb8]
fffffff007704514: b0001ba1     	adrp	x1, 0xfffffff007a79000 <_pfkey_stat_mutex_grp+0xc8>
fffffff007704518: 91116021     	add	x1, x1, #0x458
fffffff00770451c: 91110100     	add	x0, x8, #0x440
fffffff007704520: aa1303e2     	mov	x2, x19
fffffff007704524: 97f4ac9f     	bl	0xfffffff00742f7a0 <_lck_spin_init>
fffffff007704528: f9465f00     	ldr	x0, [x24, #0xcb8]
fffffff00770452c: 94004647     	bl	0xfffffff007715e48 <_fdt_init>
fffffff007704530: 90001ac8     	adrp	x8, 0xfffffff007a5c000 <_keydb_newsecreplay.site+0x8>
fffffff007704534: b9412108     	ldr	w8, [x8, #0x120]
fffffff007704538: f9465f09     	ldr	x9, [x24, #0xcb8]
fffffff00770453c: 7901c528     	strh	w8, [x9, #0xe2]
fffffff007704540: f0002248     	adrp	x8, 0xfffffff007b4f000 <_ip6q+0x48>
fffffff007704544: b94f5d08     	ldr	w8, [x8, #0xf5c]
fffffff007704548: 34004228     	cbz	w8, 0xfffffff007704d8c <_bsd_init+0x9b4>
fffffff00770454c: 90001fa9     	adrp	x9, 0xfffffff007af8000 <_pfkeystat+0x1f0>
fffffff007704550: b90edd28     	str	w8, [x9, #0xedc]
fffffff007704554: d503201f     	nop
fffffff007704558: b90ee128     	str	w8, [x9, #0xee0]
fffffff00770455c: d37df100     	lsl	x0, x8, #3
fffffff007704560: 528000e1     	mov	w1, #0x7        ; =7
fffffff007704564: 528001a2     	mov	w2, #0xd        ; =13
fffffff007704568: 97f047ec     	bl	0xfffffff007316518 <_zalloc_permanent_tag>
fffffff00770456c: 90001fa8     	adrp	x8, 0xfffffff007af8000 <_pfkeystat+0x1f0>
fffffff007704570: f9077500     	str	x0, [x8, #0xee8]
fffffff007704574: 97ef8c90     	bl	0xfffffff0072e77b4 <_current_task>
fffffff007704578: f9400328     	ldr	x8, [x25]
fffffff00770457c: eb08001f     	cmp	x0, x8
fffffff007704580: 54000080     	b.eq	0xfffffff007704590 <_bsd_init+0x1b8>
fffffff007704584: d0ffce20     	adrp	x0, 0xfffffff0070ca000 <_ip6_sprintf.digits+0x68e6>
fffffff007704588: 912d9000     	add	x0, x0, #0xb64
fffffff00770458c: 97ef00a9     	bl	0xfffffff0072c4830 <_printf>
fffffff007704590: 9400fa27     	bl	0xfffffff007742e2c <_current_uthread>
fffffff007704594: aa0003f3     	mov	x19, x0
fffffff007704598: 940afe2d     	bl	0xfffffff0079c3e4c <_mac_policy_initbsd>
fffffff00770459c: f9465f00     	ldr	x0, [x24, #0xcb8]
fffffff0077045a0: 9400feb0     	bl	0xfffffff007744060 <_session_alloc>
fffffff0077045a4: aa0003f4     	mov	x20, x0
fffffff0077045a8: 52800000     	mov	w0, #0x0        ; =0
fffffff0077045ac: 52800001     	mov	w1, #0x0        ; =0
fffffff0077045b0: 940101d8     	bl	0xfffffff007744d10 <_pgrp_alloc>
fffffff0077045b4: aa0003f5     	mov	x21, x0
fffffff0077045b8: b9003e9f     	str	wzr, [x20, #0x3c]
fffffff0077045bc: f9001014     	str	x20, [x0, #0x20]
fffffff0077045c0: 9400dfcd     	bl	0xfffffff00773c4f4 <_proc_list_lock>
fffffff0077045c4: f9465f08     	ldr	x8, [x24, #0xcb8]
fffffff0077045c8: b0001bf6     	adrp	x22, 0xfffffff007a81000 <_kcdata_object_refgrp+0x20>
fffffff0077045cc: 913082d6     	add	x22, x22, #0xc20
fffffff0077045d0: 91119100     	add	x0, x8, #0x464
fffffff0077045d4: 52800101     	mov	w1, #0x8        ; =8
fffffff0077045d8: aa1603e2     	mov	x2, x22
fffffff0077045dc: 52800023     	mov	w3, #0x1        ; =1
fffffff0077045e0: 52800004     	mov	w4, #0x0        ; =0
fffffff0077045e4: 94076a95     	bl	0xfffffff0078df038 <_os_ref_init_count_mask>
fffffff0077045e8: f9465f08     	ldr	x8, [x24, #0xcb8]
fffffff0077045ec: 9111a100     	add	x0, x8, #0x468
fffffff0077045f0: aa1603e1     	mov	x1, x22
fffffff0077045f4: 52800022     	mov	w2, #0x1        ; =1
fffffff0077045f8: 94076939     	bl	0xfffffff0078deadc <_os_ref_init_count_internal>
fffffff0077045fc: f9465f00     	ldr	x0, [x24, #0xcb8]
fffffff007704600: 9400f5ef     	bl	0xfffffff007741dbc <_proc_ref_hold_proc_task_struct>
fffffff007704604: aa1503e0     	mov	x0, x21
fffffff007704608: 9400fde6     	bl	0xfffffff007743da0 <_pghash_insert_locked>
fffffff00770460c: aa1503e8     	mov	x8, x21
fffffff007704610: f8418d0a     	ldr	x10, [x8, #0x18]!
fffffff007704614: b400014a     	cbz	x10, 0xfffffff00770463c <_bsd_init+0x264>
fffffff007704618: f9403949     	ldr	x9, [x10, #0x70]
fffffff00770461c: eb08013f     	cmp	x9, x8
fffffff007704620: 54003c21     	b.ne	0xfffffff007704da4 <_bsd_init+0x9cc>
fffffff007704624: f9465f09     	ldr	x9, [x24, #0xcb8]
fffffff007704628: aa0903eb     	mov	x11, x9
fffffff00770462c: f8068d6a     	str	x10, [x11, #0x68]!
fffffff007704630: f940010a     	ldr	x10, [x8]
fffffff007704634: f900394b     	str	x11, [x10, #0x70]
fffffff007704638: 14000003     	b	0xfffffff007704644 <_bsd_init+0x26c>
fffffff00770463c: f9465f09     	ldr	x9, [x24, #0xcb8]
fffffff007704640: f900353f     	str	xzr, [x9, #0x68]
fffffff007704644: f9000ea9     	str	x9, [x21, #0x18]
fffffff007704648: f9003928     	str	x8, [x9, #0x70]
fffffff00770464c: f900c535     	str	x21, [x9, #0x188]
fffffff007704650: b0001faa     	adrp	x10, 0xfffffff007af9000 <_hostname+0x30>
fffffff007704654: f945f54b     	ldr	x11, [x10, #0xbe8]
fffffff007704658: b0001fa8     	adrp	x8, 0xfffffff007af9000 <_hostname+0x30>
fffffff00770465c: 912fa108     	add	x8, x8, #0xbe8
fffffff007704660: b400012b     	cbz	x11, 0xfffffff007704684 <_bsd_init+0x2ac>
fffffff007704664: f940056c     	ldr	x12, [x11, #0x8]
fffffff007704668: eb08019f     	cmp	x12, x8
fffffff00770466c: 54003a01     	b.ne	0xfffffff007704dac <_bsd_init+0x9d4>
fffffff007704670: f900012b     	str	x11, [x9]
fffffff007704674: f9465f09     	ldr	x9, [x24, #0xcb8]
fffffff007704678: f945f54a     	ldr	x10, [x10, #0xbe8]
fffffff00770467c: f9000549     	str	x9, [x10, #0x8]
fffffff007704680: 14000003     	b	0xfffffff00770468c <_bsd_init+0x2b4>
fffffff007704684: f900013f     	str	xzr, [x9]
fffffff007704688: f9465f09     	ldr	x9, [x24, #0xcb8]
fffffff00770468c: f9000109     	str	x9, [x8]
fffffff007704690: f9000528     	str	x8, [x9, #0x8]
fffffff007704694: 90ffd5a8     	adrp	x8, 0xfffffff0071b8000 <_sysctl__debug_proc_exit_lpexit_spinning+0x8>
fffffff007704698: f943c909     	ldr	x9, [x8, #0x790]
fffffff00770469c: f940012a     	ldr	x10, [x9]
fffffff0077046a0: b400012a     	cbz	x10, 0xfffffff0077046c4 <_bsd_init+0x2ec>
fffffff0077046a4: f9400d4b     	ldr	x11, [x10, #0x18]
fffffff0077046a8: eb09017f     	cmp	x11, x9
fffffff0077046ac: 54003841     	b.ne	0xfffffff007704db4 <_bsd_init+0x9dc>
fffffff0077046b0: aa1403eb     	mov	x11, x20
fffffff0077046b4: f8010d6a     	str	x10, [x11, #0x10]!
fffffff0077046b8: f940012a     	ldr	x10, [x9]
fffffff0077046bc: f9000d4b     	str	x11, [x10, #0x18]
fffffff0077046c0: 14000002     	b	0xfffffff0077046c8 <_bsd_init+0x2f0>
fffffff0077046c4: f9000a9f     	str	xzr, [x20, #0x10]
fffffff0077046c8: f9000134     	str	x20, [x9]
fffffff0077046cc: f943c908     	ldr	x8, [x8, #0x790]
fffffff0077046d0: f9000e88     	str	x8, [x20, #0x18]
fffffff0077046d4: 9400df8b     	bl	0xfffffff00773c500 <_proc_list_unlock>
fffffff0077046d8: f9465f00     	ldr	x0, [x24, #0xcb8]
fffffff0077046dc: f9400321     	ldr	x1, [x25]
fffffff0077046e0: 9400f981     	bl	0xfffffff007742ce4 <_proc_set_task>
fffffff0077046e4: d0ffd568     	adrp	x8, 0xfffffff0071b2000 <_sysctl__kern_entropy_health_adaptive_proportion_test_max_observation_count+0x18>
fffffff0077046e8: 39717109     	ldrb	w9, [x8, #0xc5c]
fffffff0077046ec: f9465f08     	ldr	x8, [x24, #0xcb8]
fffffff0077046f0: 36000089     	tbz	w9, #0x0, 0xfffffff007704700 <_bsd_init+0x328>
fffffff0077046f4: b9445509     	ldr	w9, [x8, #0x454]
fffffff0077046f8: 32140129     	orr	w9, w9, #0x1000
fffffff0077046fc: b9045509     	str	w9, [x8, #0x454]
fffffff007704700: 91046269     	add	x9, x19, #0x118
fffffff007704704: f9008e7f     	str	xzr, [x19, #0x118]
fffffff007704708: f9404d08     	ldr	x8, [x8, #0x98]
fffffff00770470c: f9009268     	str	x8, [x19, #0x120]
fffffff007704710: f9000113     	str	x19, [x8]
fffffff007704714: f9465f08     	ldr	x8, [x24, #0xcb8]
fffffff007704718: f9004d09     	str	x9, [x8, #0x98]
fffffff00770471c: f94666e0     	ldr	x0, [x23, #0xcc8]
fffffff007704720: 940b0a61     	bl	0xfffffff0079c70a4 <_mac_cred_label_associate_kernel>
fffffff007704724: f9465f00     	ldr	x0, [x24, #0xcb8]
fffffff007704728: f94666e1     	ldr	x1, [x23, #0xcc8]
fffffff00770472c: 9400e2d8     	bl	0xfffffff00773d28c <_proc_update_creds_onproc>
fffffff007704730: f9465f08     	ldr	x8, [x24, #0xcb8]
fffffff007704734: 91188109     	add	x9, x8, #0x620
fffffff007704738: f903111f     	str	xzr, [x8, #0x620]
fffffff00770473c: f9031509     	str	x9, [x8, #0x628]
fffffff007704740: 9118c109     	add	x9, x8, #0x630
fffffff007704744: f903191f     	str	xzr, [x8, #0x630]
fffffff007704748: f9031d09     	str	x9, [x8, #0x638]
fffffff00770474c: b9047d1f     	str	wzr, [x8, #0x47c]
fffffff007704750: 6f07e7e0     	movi.2d	v0, #0xffffffffffffffff
fffffff007704754: 6ee0f800     	fneg.2d	v0, v0
fffffff007704758: f0002253     	adrp	x19, 0xfffffff007b4f000 <_ip6q+0x48>
fffffff00770475c: 913d8273     	add	x19, x19, #0xf60
fffffff007704760: ad008260     	stp	q0, q0, [x19, #0x10]
fffffff007704764: 3d801e60     	str	q0, [x19, #0x70]
fffffff007704768: d0ffc8e8     	adrp	x8, 0xfffffff007022000 <_addrsel_policy_init.defaddrsel+0x50>
fffffff00770476c: 3dc1f901     	ldr	q1, [x8, #0x7e0]
fffffff007704770: 90001ae8     	adrp	x8, 0xfffffff007a60000 <_sock_filter_head>
fffffff007704774: b982ad08     	ldrsw	x8, [x8, #0x2ac]
fffffff007704778: 90001ae9     	adrp	x9, 0xfffffff007a60000 <_sock_filter_head>
fffffff00770477c: b982a929     	ldrsw	x9, [x9, #0x2a8]
fffffff007704780: a9082668     	stp	x8, x9, [x19, #0x80]
fffffff007704784: 90001ac8     	adrp	x8, 0xfffffff007a5c000 <_keydb_newsecreplay.site+0x8>
fffffff007704788: 9104a108     	add	x8, x8, #0x128
fffffff00770478c: 3dc00102     	ldr	q2, [x8]
fffffff007704790: 90001ac8     	adrp	x8, 0xfffffff007a5c000 <_keydb_newsecreplay.site+0x8>
fffffff007704794: 9104e108     	add	x8, x8, #0x138
fffffff007704798: 3d802661     	str	q1, [x19, #0x90]
fffffff00770479c: 3dc00101     	ldr	q1, [x8]
fffffff0077047a0: ad018a61     	stp	q1, q2, [x19, #0x30]
fffffff0077047a4: 90001ac8     	adrp	x8, 0xfffffff007a5c000 <_keydb_newsecreplay.site+0x8>
fffffff0077047a8: 91052108     	add	x8, x8, #0x148
fffffff0077047ac: 3dc00101     	ldr	q1, [x8]
fffffff0077047b0: ad028261     	stp	q1, q0, [x19, #0x50]
fffffff0077047b4: b0001be1     	adrp	x1, 0xfffffff007a81000 <_kcdata_object_refgrp+0x20>
fffffff0077047b8: 91324021     	add	x1, x1, #0xc90
fffffff0077047bc: f9005661     	str	x1, [x19, #0xa8]
fffffff0077047c0: 91028260     	add	x0, x19, #0xa0
fffffff0077047c4: 52800022     	mov	w2, #0x1        ; =1
fffffff0077047c8: 940768c5     	bl	0xfffffff0078deadc <_os_ref_init_count_internal>
fffffff0077047cc: f9465f08     	ldr	x8, [x24, #0xcb8]
fffffff0077047d0: f900c113     	str	x19, [x8, #0x180]
fffffff0077047d4: 90002269     	adrp	x9, 0xfffffff007b50000 <_limit0+0xa0>
fffffff0077047d8: 91004129     	add	x9, x9, #0x10
fffffff0077047dc: f900bd09     	str	x9, [x8, #0x178]
fffffff0077047e0: f903c51f     	str	xzr, [x8, #0x788]
fffffff0077047e4: 52800000     	mov	w0, #0x0        ; =0
fffffff0077047e8: 52800021     	mov	w1, #0x1        ; =1
fffffff0077047ec: 9400f075     	bl	0xfffffff0077409c0 <_chgproccnt>
fffffff0077047f0: d0ffd388     	adrp	x8, 0xfffffff007176000 <_thread_act_subsystem+0x230>
fffffff0077047f4: d503201f     	nop
fffffff0077047f8: f9442d00     	ldr	x0, [x8, #0x858]
fffffff0077047fc: f0002248     	adrp	x8, 0xfffffff007b4f000 <_ip6q+0x48>
fffffff007704800: b98f5902     	ldrsw	x2, [x8, #0xf58]
fffffff007704804: d0ffd561     	adrp	x1, 0xfffffff0071b2000 <_sysctl__kern_entropy_health_adaptive_proportion_test_max_observation_count+0x18>
fffffff007704808: 9131a021     	add	x1, x1, #0xc68
fffffff00770480c: 52800023     	mov	w3, #0x1        ; =1
fffffff007704810: 52880004     	mov	w4, #0x4000     ; =16384
fffffff007704814: 52800025     	mov	w5, #0x1        ; =1
fffffff007704818: 72a00205     	movk	w5, #0x10, lsl #16
fffffff00770481c: 52800046     	mov	w6, #0x2        ; =2
fffffff007704820: 97f1bb05     	bl	0xfffffff007373434 <_kmem_suballoc>
fffffff007704824: 90001fa8     	adrp	x8, 0xfffffff007af8000 <_pfkeystat+0x1f0>
fffffff007704828: f9079d01     	str	x1, [x8, #0xf38]
fffffff00770482c: 97f63a26     	bl	0xfffffff0074930c4 <_bsd_bufferinit>
fffffff007704830: 940c5e2f     	bl	0xfffffff007a1c0ec <_sheng_pmgr_run>
fffffff007704834: 9407f8d0     	bl	0xfffffff007902b74 <_IOKitInitializeTime>
fffffff007704838: 97f6b4cc     	bl	0xfffffff0074b1b68 <_vfsinit>
fffffff00770483c: b9002bff     	str	wzr, [sp, #0x28]
fffffff007704840: d0ffce20     	adrp	x0, 0xfffffff0070ca000 <_ip6_sprintf.digits+0x68e6>
fffffff007704844: 9133e000     	add	x0, x0, #0xcf8
fffffff007704848: 9100a3e1     	add	x1, sp, #0x28
fffffff00770484c: 52800082     	mov	w2, #0x4        ; =4
fffffff007704850: 940aec3c     	bl	0xfffffff0079bf940 <_PE_parse_boot_argn>
fffffff007704854: 340003e0     	cbz	w0, 0xfffffff0077048d0 <_bsd_init+0x4f8>
fffffff007704858: b9402be8     	ldr	w8, [sp, #0x28]
fffffff00770485c: 340003a8     	cbz	w8, 0xfffffff0077048d0 <_bsd_init+0x4f8>
fffffff007704860: d0ffce20     	adrp	x0, 0xfffffff0070ca000 <_ip6_sprintf.digits+0x68e6>
fffffff007704864: 91342800     	add	x0, x0, #0xd0a
fffffff007704868: 94073eed     	bl	0xfffffff0078d441c <_OSKextLoadKextWithIdentifier>
fffffff00770486c: 90001ac8     	adrp	x8, 0xfffffff007a5c000 <_keydb_newsecreplay.site+0x8>
fffffff007704870: b9015900     	str	w0, [x8, #0x158]
fffffff007704874: 97f6b617     	bl	0xfffffff0074b20d0 <_mount_list_lock>
fffffff007704878: b0001a88     	adrp	x8, 0xfffffff007a55000 <_sdt_args+0x5b60>
fffffff00770487c: d503201f     	nop
fffffff007704880: f9433914     	ldr	x20, [x8, #0x670]
fffffff007704884: b4000234     	cbz	x20, 0xfffffff0077048c8 <_bsd_init+0x4f0>
fffffff007704888: d0ffcc93     	adrp	x19, 0xfffffff007096000 <___doprnt.digits+0x39ae7>
fffffff00770488c: 912faa73     	add	x19, x19, #0xbea
fffffff007704890: 91002280     	add	x0, x20, #0x8
fffffff007704894: aa1303e1     	mov	x1, x19
fffffff007704898: 528001e2     	mov	w2, #0xf        ; =15
fffffff00770489c: 97f4db25     	bl	0xfffffff00743b530 <_strncmp>
fffffff0077048a0: 34000080     	cbz	w0, 0xfffffff0077048b0 <_bsd_init+0x4d8>
fffffff0077048a4: f9401a94     	ldr	x20, [x20, #0x30]
fffffff0077048a8: b5ffff54     	cbnz	x20, 0xfffffff007704890 <_bsd_init+0x4b8>
fffffff0077048ac: 14000007     	b	0xfffffff0077048c8 <_bsd_init+0x4f0>
fffffff0077048b0: 90001fa8     	adrp	x8, 0xfffffff007af8000 <_pfkeystat+0x1f0>
fffffff0077048b4: 52800029     	mov	w9, #0x1        ; =1
fffffff0077048b8: b90f2d09     	str	w9, [x8, #0xf2c]
fffffff0077048bc: f9400288     	ldr	x8, [x20]
fffffff0077048c0: 90001fa9     	adrp	x9, 0xfffffff007af8000 <_pfkeystat+0x1f0>
fffffff0077048c4: f9079928     	str	x8, [x9, #0xf30]
fffffff0077048c8: 97f6b605     	bl	0xfffffff0074b20dc <_mount_list_unlock>
fffffff0077048cc: 97fffec0     	bl	0xfffffff0077043cc <_native_apfs_probe_checkpoint>
fffffff0077048d0: b9002bff     	str	wzr, [sp, #0x28]
fffffff0077048d4: d0ffce20     	adrp	x0, 0xfffffff0070ca000 <_ip6_sprintf.digits+0x68e6>
fffffff0077048d8: 91349400     	add	x0, x0, #0xd25
fffffff0077048dc: 9100a3e1     	add	x1, sp, #0x28
fffffff0077048e0: 52800082     	mov	w2, #0x4        ; =4
fffffff0077048e4: 940aec17     	bl	0xfffffff0079bf940 <_PE_parse_boot_argn>
fffffff0077048e8: 340002a0     	cbz	w0, 0xfffffff00770493c <_bsd_init+0x564>
fffffff0077048ec: b9402be8     	ldr	w8, [sp, #0x28]
fffffff0077048f0: 34000268     	cbz	w8, 0xfffffff00770493c <_bsd_init+0x564>
fffffff0077048f4: d0ffce20     	adrp	x0, 0xfffffff0070ca000 <_ip6_sprintf.digits+0x68e6>
fffffff0077048f8: 91350800     	add	x0, x0, #0xd42
fffffff0077048fc: 94073ec8     	bl	0xfffffff0078d441c <_OSKextLoadKextWithIdentifier>
fffffff007704900: 90001ad3     	adrp	x19, 0xfffffff007a5c000 <_keydb_newsecreplay.site+0x8>
fffffff007704904: b9016260     	str	w0, [x19, #0x160]
fffffff007704908: 97fffeb3     	bl	0xfffffff0077043d4 <_native_mobile_graphics_probe_checkpoint>
fffffff00770490c: b81a43bf     	stur	wzr, [x29, #-0x5c]
fffffff007704910: b9416268     	ldr	w8, [x19, #0x160]
fffffff007704914: 35000148     	cbnz	w8, 0xfffffff00770493c <_bsd_init+0x564>
fffffff007704918: d0ffce20     	adrp	x0, 0xfffffff0070ca000 <_ip6_sprintf.digits+0x68e6>
fffffff00770491c: 9135a400     	add	x0, x0, #0xd69
fffffff007704920: d10173a1     	sub	x1, x29, #0x5c
fffffff007704924: 52800082     	mov	w2, #0x4        ; =4
fffffff007704928: 940aec06     	bl	0xfffffff0079bf940 <_PE_parse_boot_argn>
fffffff00770492c: 34000080     	cbz	w0, 0xfffffff00770493c <_bsd_init+0x564>
fffffff007704930: b85a43a8     	ldur	w8, [x29, #-0x5c]
fffffff007704934: 34000048     	cbz	w8, 0xfffffff00770493c <_bsd_init+0x564>
fffffff007704938: 9409bae5     	bl	0xfffffff0079734cc <_native_mobile_graphics_client_probe>
fffffff00770493c: b9002bff     	str	wzr, [sp, #0x28]
fffffff007704940: d0ffce20     	adrp	x0, 0xfffffff0070ca000 <_ip6_sprintf.digits+0x68e6>
fffffff007704944: 91362000     	add	x0, x0, #0xd88
fffffff007704948: 9100a3e1     	add	x1, sp, #0x28
fffffff00770494c: 52800082     	mov	w2, #0x4        ; =4
fffffff007704950: 940aebfc     	bl	0xfffffff0079bf940 <_PE_parse_boot_argn>
fffffff007704954: 34000120     	cbz	w0, 0xfffffff007704978 <_bsd_init+0x5a0>
fffffff007704958: b9402be8     	ldr	w8, [sp, #0x28]
fffffff00770495c: 340000e8     	cbz	w8, 0xfffffff007704978 <_bsd_init+0x5a0>
fffffff007704960: d0ffce20     	adrp	x0, 0xfffffff0070ca000 <_ip6_sprintf.digits+0x68e6>
fffffff007704964: 91366c00     	add	x0, x0, #0xd9b
fffffff007704968: 94073ead     	bl	0xfffffff0078d441c <_OSKextLoadKextWithIdentifier>
fffffff00770496c: 90001ac8     	adrp	x8, 0xfffffff007a5c000 <_keydb_newsecreplay.site+0x8>
fffffff007704970: b9015d00     	str	w0, [x8, #0x15c]
fffffff007704974: 97fffe97     	bl	0xfffffff0077043d0 <_native_iogpu_probe_checkpoint>
fffffff007704978: 94037bf0     	bl	0xfffffff0077e3938 <_proc_uuid_policy_init>
fffffff00770497c: 940252ee     	bl	0xfffffff007799534 <_mbinit>
fffffff007704980: 97fbc08c     	bl	0xfffffff0075f4bb0 <_restricted_in_port_init>
fffffff007704984: 940076c9     	bl	0xfffffff0077224a8 <_knote_init>
fffffff007704988: 94033864     	bl	0xfffffff0077d2b18 <_eventhandler_init>
fffffff00770498c: 940022fd     	bl	0xfffffff00770d580 <_aio_init>
fffffff007704990: 97ffe06c     	bl	0xfffffff0076fcb40 <_pthread_init>
fffffff007704994: 940304b9     	bl	0xfffffff0077c5c78 <_pshm_cache_init>
fffffff007704998: 9402fd91     	bl	0xfffffff0077c3fdc <_psem_cache_init>
fffffff00770499c: 97fbbd99     	bl	0xfffffff0075f4000 <_nwk_wq_init>
fffffff0077049a0: 97f856f8     	bl	0xfffffff00751a580 <_dlil_init>
fffffff0077049a4: 9402815b     	bl	0xfffffff0077a4f10 <_socketinit>
fffffff0077049a8: 94024c43     	bl	0xfffffff007797ab4 <_domaininit>
fffffff0077049ac: 97fb5e61     	bl	0xfffffff0075dc330 <_iptap_init>
fffffff0077049b0: 97fd8f25     	bl	0xfffffff007668644 <_flow_divert_init>
fffffff0077049b4: 9403c27e     	bl	0xfffffff0077f53ac <_skywalk_init>
fffffff0077049b8: 97f9af9f     	bl	0xfffffff007570834 <_necp_init>
fffffff0077049bc: 97fa6c0c     	bl	0xfffffff00759f9ec <_netagent_init>
fffffff0077049c0: 9401930a     	bl	0xfffffff0077695e8 <_memorystatus_freeze_init>
fffffff0077049c4: 94016049     	bl	0xfffffff00775cae8 <_memorystatus_init>
fffffff0077049c8: f9465f08     	ldr	x8, [x24, #0xcb8]
fffffff0077049cc: b9470509     	ldr	w9, [x8, #0x704]
fffffff0077049d0: 32140129     	orr	w9, w9, #0x1000
fffffff0077049d4: b9070509     	str	w9, [x8, #0x704]
fffffff0077049d8: 52807ce9     	mov	w9, #0x3e7      ; =999
fffffff0077049dc: 0e040d20     	dup.2s	v0, w9
fffffff0077049e0: fd038500     	str	d0, [x8, #0x708]
fffffff0077049e4: 9401abfd     	bl	0xfffffff00776f9d8 <_sysctl_mib_init>
fffffff0077049e8: d0ffce20     	adrp	x0, 0xfffffff0070ca000 <_ip6_sprintf.digits+0x68e6>
fffffff0077049ec: 91336800     	add	x0, x0, #0xcda
fffffff0077049f0: 940af806     	bl	0xfffffff0079c2a08 <_kprintf>
fffffff0077049f4: 940666ea     	bl	0xfffffff00789e59c <_kminit>
fffffff0077049f8: 90001ae8     	adrp	x8, 0xfffffff007a60000 <_sock_filter_head>
fffffff0077049fc: d503201f     	nop
fffffff007704a00: f9417508     	ldr	x8, [x8, #0x2e8]
fffffff007704a04: b4000128     	cbz	x8, 0xfffffff007704a28 <_bsd_init+0x650>
fffffff007704a08: 90001ae9     	adrp	x9, 0xfffffff007a60000 <_sock_filter_head>
fffffff007704a0c: 910b8129     	add	x9, x9, #0x2e0
fffffff007704a10: aa0903f3     	mov	x19, x9
fffffff007704a14: b9400120     	ldr	w0, [x9]
fffffff007704a18: d63f0100     	blr	x8
fffffff007704a1c: 91004269     	add	x9, x19, #0x10
fffffff007704a20: f9400e68     	ldr	x8, [x19, #0x18]
fffffff007704a24: b5ffff68     	cbnz	x8, 0xfffffff007704a10 <_bsd_init+0x638>
fffffff007704a28: 940a57f8     	bl	0xfffffff00799aa08 <_IOKitBSDInit>
fffffff007704a2c: 97f5c2e4     	bl	0xfffffff0074755bc <_dtrace_postinit>
fffffff007704a30: 97f8a09b     	bl	0xfffffff00752cc9c <_loopattach>
fffffff007704a34: 97f89c9c     	bl	0xfffffff00752bca4 <_ether_family_init>
fffffff007704a38: 97fb788a     	bl	0xfffffff0075e2c60 <_cfil_init>
fffffff007704a3c: 97fbb592     	bl	0xfffffff0075f2084 <_pkt_mnglr_init>
fffffff007704a40: 97f960cc     	bl	0xfffffff00755cd70 <_utun_register_control>
fffffff007704a44: 97fe62d6     	bl	0xfffffff00769d59c <_ipsec_init>
fffffff007704a48: 97f90be8     	bl	0xfffffff0075479e8 <_netsrc_init>
fffffff007704a4c: 97f90dc9     	bl	0xfffffff007548170 <_nstat_init>
fffffff007704a50: 97fdd638     	bl	0xfffffff00767a330 <_mptcp_control_register>
fffffff007704a54: 97f8c304     	bl	0xfffffff007535664 <_if_redirect_init>
fffffff007704a58: 97fbc2f6     	bl	0xfffffff0075f5630 <_kctl_test_init>
fffffff007704a5c: 97f84bc9     	bl	0xfffffff007517980 <_net_init_run>
fffffff007704a60: d2800000     	mov	x0, #0x0        ; =0
fffffff007704a64: 9401b96b     	bl	0xfffffff007773010 <_inittodr>
fffffff007704a68: 90001fb3     	adrp	x19, 0xfffffff007af8000 <_pfkeystat+0x1f0>
fffffff007704a6c: 913d0273     	add	x19, x19, #0xf40
fffffff007704a70: 90001fb4     	adrp	x20, 0xfffffff007af8000 <_pfkeystat+0x1f0>
fffffff007704a74: 913ca294     	add	x20, x20, #0xf28
fffffff007704a78: f0ffeb39     	adrp	x25, 0xfffffff00746b000 <_gss_krb5_make_context+0x3f8>
fffffff007704a7c: 910d6339     	add	x25, x25, #0x358
fffffff007704a80: 90001efc     	adrp	x28, 0xfffffff007ae0000 <_strcache_mtx_locks+0x3330>
fffffff007704a84: 9133c39c     	add	x28, x28, #0xcf0
fffffff007704a88: 90001fb8     	adrp	x24, 0xfffffff007af8000 <_pfkeystat+0x1f0>
fffffff007704a8c: d0ffce35     	adrp	x21, 0xfffffff0070ca000 <_ip6_sprintf.digits+0x68e6>
fffffff007704a90: 912fc2b5     	add	x21, x21, #0xbf0
fffffff007704a94: d0ffce36     	adrp	x22, 0xfffffff0070ca000 <_ip6_sprintf.digits+0x68e6>
fffffff007704a98: 9136ded6     	add	x22, x22, #0xdb7
fffffff007704a9c: 52a0c01a     	mov	w26, #0x6000000 ; =100663296
fffffff007704aa0: d0ffce37     	adrp	x23, 0xfffffff0070ca000 <_ip6_sprintf.digits+0x68e6>
fffffff007704aa4: 913812f7     	add	x23, x23, #0xe04
fffffff007704aa8: b9002bff     	str	wzr, [sp, #0x28]
fffffff007704aac: 9100a3e3     	add	x3, sp, #0x28
fffffff007704ab0: aa1303e0     	mov	x0, x19
fffffff007704ab4: 52800401     	mov	w1, #0x20       ; =32
fffffff007704ab8: aa1403e2     	mov	x2, x20
fffffff007704abc: 940a5ba0     	bl	0xfffffff00799b93c <_IOFindBSDRoot>
fffffff007704ac0: 34000180     	cbz	w0, 0xfffffff007704af0 <_bsd_init+0x718>
fffffff007704ac4: f90003e0     	str	x0, [sp]
fffffff007704ac8: aa1603e0     	mov	x0, x22
fffffff007704acc: 97eeff59     	bl	0xfffffff0072c4830 <_printf>
fffffff007704ad0: 90001fa8     	adrp	x8, 0xfffffff007af8000 <_pfkeystat+0x1f0>
fffffff007704ad4: b90f291a     	str	w26, [x8, #0xf28]
fffffff007704ad8: aa1303e0     	mov	x0, x19
fffffff007704adc: aa1703e1     	mov	x1, x23
fffffff007704ae0: 52800402     	mov	w2, #0x20       ; =32
fffffff007704ae4: 97f3c155     	bl	0xfffffff0073f5038 <_strlcpy>
fffffff007704ae8: d280001b     	mov	x27, #0x0       ; =0
fffffff007704aec: 14000004     	b	0xfffffff007704afc <_bsd_init+0x724>
fffffff007704af0: 3940a3e8     	ldrb	w8, [sp, #0x28]
fffffff007704af4: 7200011f     	tst	w8, #0x1
fffffff007704af8: 9a9903fb     	csel	x27, xzr, x25, eq
fffffff007704afc: f900039b     	str	x27, [x28]
fffffff007704b00: 97f6c4a7     	bl	0xfffffff0074b5d9c <_vfs_mountroot>
fffffff007704b04: 34000100     	cbz	w0, 0xfffffff007704b24 <_bsd_init+0x74c>
fffffff007704b08: 393d031f     	strb	wzr, [x24, #0xf40]
fffffff007704b0c: eb19037f     	cmp	x27, x25
fffffff007704b10: 54000480     	b.eq	0xfffffff007704ba0 <_bsd_init+0x7c8>
fffffff007704b14: f90003e0     	str	x0, [sp]
fffffff007704b18: aa1503e0     	mov	x0, x21
fffffff007704b1c: 97eeff45     	bl	0xfffffff0072c4830 <_printf>
fffffff007704b20: 17ffffe2     	b	0xfffffff007704aa8 <_bsd_init+0x6d0>
fffffff007704b24: 90001fa0     	adrp	x0, 0xfffffff007af8000 <_pfkeystat+0x1f0>
fffffff007704b28: 913d0000     	add	x0, x0, #0xf40
fffffff007704b2c: 940a5f02     	bl	0xfffffff00799c734 <_IOSecureBSDRoot>
fffffff007704b30: b0001f08     	adrp	x8, 0xfffffff007ae5000 <_native_lookup_log+0x42c8>
fffffff007704b34: d503201f     	nop
fffffff007704b38: f941dd14     	ldr	x20, [x8, #0x3b8]
fffffff007704b3c: b9407288     	ldr	w8, [x20, #0x70]
fffffff007704b40: 32120108     	orr	w8, w8, #0x4000
fffffff007704b44: b9007288     	str	w8, [x20, #0x70]
fffffff007704b48: 97f765f6     	bl	0xfffffff0074de320 <_vfs_context_kernel>
fffffff007704b4c: aa0003f3     	mov	x19, x0
fffffff007704b50: d101a3a1     	sub	x1, x29, #0x68
fffffff007704b54: aa1403e0     	mov	x0, x20
fffffff007704b58: aa1303e2     	mov	x2, x19
fffffff007704b5c: 97f7603e     	bl	0xfffffff0074dcc54 <_VFS_ROOT>
fffffff007704b60: 350013c0     	cbnz	w0, 0xfffffff007704dd8 <_bsd_init+0xa00>
fffffff007704b64: f85983a0     	ldur	x0, [x29, #-0x68]
fffffff007704b68: 97f6ceac     	bl	0xfffffff0074b8618 <_vnode_ref>
fffffff007704b6c: f85983a0     	ldur	x0, [x29, #-0x68]
fffffff007704b70: 97f6c2c7     	bl	0xfffffff0074b568c <_vnode_put>
fffffff007704b74: 90001ec0     	adrp	x0, 0xfffffff007adc000 <_pc_trace_buf+0xdc8>
fffffff007704b78: 91320000     	add	x0, x0, #0xc80
fffffff007704b7c: 97eec15c     	bl	0xfffffff0072b50ec <_lck_rw_lock_exclusive>
fffffff007704b80: f85983a9     	ldur	x9, [x29, #-0x68]
fffffff007704b84: d0ffd576     	adrp	x22, 0xfffffff0071b2000 <_sysctl__kern_entropy_health_adaptive_proportion_test_max_observation_count+0x18>
fffffff007704b88: b40003c9     	cbz	x9, 0xfffffff007704c00 <_bsd_init+0x828>
fffffff007704b8c: f9406d20     	ldr	x0, [x9, #0xd8]
fffffff007704b90: b40003a0     	cbz	x0, 0xfffffff007704c04 <_bsd_init+0x82c>
fffffff007704b94: 5280000a     	mov	w10, #0x0       ; =0
fffffff007704b98: f944c008     	ldr	x8, [x0, #0x980]
fffffff007704b9c: 1400001c     	b	0xfffffff007704c0c <_bsd_init+0x834>
fffffff007704ba0: b0ffcbe1     	adrp	x1, 0xfffffff007081000 <___doprnt.digits+0x24ae7>
fffffff007704ba4: 912d7021     	add	x1, x1, #0xb5c
fffffff007704ba8: aa0003f6     	mov	x22, x0
fffffff007704bac: 52800000     	mov	w0, #0x0        ; =0
fffffff007704bb0: 940af61a     	bl	0xfffffff0079c2418 <_PE_display_icon>
fffffff007704bb4: 52800000     	mov	w0, #0x0        ; =0
fffffff007704bb8: 52800001     	mov	w1, #0x0        ; =0
fffffff007704bbc: 97f3ea1a     	bl	0xfffffff0073ff424 <_vc_progress_set>
fffffff007704bc0: 52800035     	mov	w21, #0x1       ; =1
fffffff007704bc4: d0ffce33     	adrp	x19, 0xfffffff0070ca000 <_ip6_sprintf.digits+0x68e6>
fffffff007704bc8: 912e8a73     	add	x19, x19, #0xba2
fffffff007704bcc: 529d4c17     	mov	w23, #0xea60    ; =60000
fffffff007704bd0: d0ffce34     	adrp	x20, 0xfffffff0070ca000 <_ip6_sprintf.digits+0x68e6>
fffffff007704bd4: 912f6294     	add	x20, x20, #0xbd8
fffffff007704bd8: 940af154     	bl	0xfffffff0079c1128 <_PE_boot_args>
fffffff007704bdc: a90003f6     	stp	x22, x0, [sp]
fffffff007704be0: aa1303e0     	mov	x0, x19
fffffff007704be4: 97eeff13     	bl	0xfffffff0072c4830 <_printf>
fffffff007704be8: aa1403e0     	mov	x0, x20
fffffff007704bec: 97eeff11     	bl	0xfffffff0072c4830 <_printf>
fffffff007704bf0: 1b177ea0     	mul	w0, w21, w23
fffffff007704bf4: 9407f33e     	bl	0xfffffff0079018ec <_IOSleep>
fffffff007704bf8: 531f7ab5     	lsl	w21, w21, #1
fffffff007704bfc: 17fffff7     	b	0xfffffff007704bd8 <_bsd_init+0x800>
fffffff007704c00: d2800000     	mov	x0, #0x0        ; =0
fffffff007704c04: d2800008     	mov	x8, #0x0        ; =0
fffffff007704c08: 5280002a     	mov	w10, #0x1       ; =1
fffffff007704c0c: 90001ef5     	adrp	x21, 0xfffffff007ae0000 <_strcache_mtx_locks+0x3330>
fffffff007704c10: 913422b5     	add	x21, x21, #0xd08
fffffff007704c14: f94002b4     	ldr	x20, [x21]
fffffff007704c18: b940552b     	ldr	w11, [x9, #0x54]
fffffff007704c1c: 3200016b     	orr	w11, w11, #0x1
fffffff007704c20: b900552b     	str	w11, [x9, #0x54]
fffffff007704c24: 90001fab     	adrp	x11, 0xfffffff007af8000 <_pfkeystat+0x1f0>
fffffff007704c28: f9079168     	str	x8, [x11, #0xf20]
fffffff007704c2c: f90002a9     	str	x9, [x21]
fffffff007704c30: f9465ecb     	ldr	x11, [x22, #0xcb8]
fffffff007704c34: f9008d69     	str	x9, [x11, #0x118]
fffffff007704c38: b4000088     	cbz	x8, 0xfffffff007704c48 <_bsd_init+0x870>
fffffff007704c3c: aa0803e0     	mov	x0, x8
fffffff007704c40: 97f76670     	bl	0xfffffff0074de600 <_vnode_specrdev>
fffffff007704c44: 14000006     	b	0xfffffff007704c5c <_bsd_init+0x884>
fffffff007704c48: 3600006a     	tbz	w10, #0x0, 0xfffffff007704c54 <_bsd_init+0x87c>
fffffff007704c4c: 12800000     	mov	w0, #-0x1       ; =-1
fffffff007704c50: 14000003     	b	0xfffffff007704c5c <_bsd_init+0x884>
fffffff007704c54: 97f76228     	bl	0xfffffff0074dd4f4 <_vfs_statfs>
fffffff007704c58: b9403c00     	ldr	w0, [x0, #0x3c]
fffffff007704c5c: 90001fa8     	adrp	x8, 0xfffffff007af8000 <_pfkeystat+0x1f0>
fffffff007704c60: b90f2900     	str	w0, [x8, #0xf28]
fffffff007704c64: b4000074     	cbz	x20, 0xfffffff007704c70 <_bsd_init+0x898>
fffffff007704c68: aa1403e0     	mov	x0, x20
fffffff007704c6c: 97f6c690     	bl	0xfffffff0074b66ac <_vnode_rele>
fffffff007704c70: 90001ec0     	adrp	x0, 0xfffffff007adc000 <_pc_trace_buf+0xdc8>
fffffff007704c74: 91320000     	add	x0, x0, #0xc80
fffffff007704c78: 97eec7d4     	bl	0xfffffff0072b6bc8 <_lck_rw_unlock_exclusive>
fffffff007704c7c: f81983bf     	stur	xzr, [x29, #-0x68]
fffffff007704c80: 97fffda8     	bl	0xfffffff007704320 <_bsd_rooted_ramdisk>
fffffff007704c84: 37000120     	tbnz	w0, #0x0, 0xfffffff007704ca8 <_bsd_init+0x8d0>
fffffff007704c88: f94002a0     	ldr	x0, [x21]
fffffff007704c8c: 528d0661     	mov	w1, #0x6833     ; =26675
fffffff007704c90: 72b00081     	movk	w1, #0x8004, lsl #16
fffffff007704c94: d2800002     	mov	x2, #0x0        ; =0
fffffff007704c98: 52800003     	mov	w3, #0x0        ; =0
fffffff007704c9c: aa1303e4     	mov	x4, x19
fffffff007704ca0: 97f76d19     	bl	0xfffffff0074e0104 <_VNOP_IOCTL>
fffffff007704ca4: 35000ac0     	cbnz	w0, 0xfffffff007704dfc <_bsd_init+0xa24>
fffffff007704ca8: eb19037f     	cmp	x27, x25
fffffff007704cac: 540000c0     	b.eq	0xfffffff007704cc4 <_bsd_init+0x8ec>
fffffff007704cb0: 9403721a     	bl	0xfffffff0077e1518 <_imageboot_needed>
fffffff007704cb4: 340003e0     	cbz	w0, 0xfffffff007704d30 <_bsd_init+0x958>
fffffff007704cb8: 9403757e     	bl	0xfffffff0077e22b0 <_imageboot_setup>
fffffff007704cbc: 940a5e6f     	bl	0xfffffff00799c678 <_IOSetImageBoot>
fffffff007704cc0: 1400001c     	b	0xfffffff007704d30 <_bsd_init+0x958>
fffffff007704cc4: 97f59bfe     	bl	0xfffffff00746bcbc <_netboot_setup>
fffffff007704cc8: 34000320     	cbz	w0, 0xfffffff007704d2c <_bsd_init+0x954>
fffffff007704ccc: aa0003f3     	mov	x19, x0
fffffff007704cd0: b0ffcbe1     	adrp	x1, 0xfffffff007081000 <___doprnt.digits+0x24ae7>
fffffff007704cd4: 912d7021     	add	x1, x1, #0xb5c
fffffff007704cd8: 52800000     	mov	w0, #0x0        ; =0
fffffff007704cdc: 940af5cf     	bl	0xfffffff0079c2418 <_PE_display_icon>
fffffff007704ce0: 52800000     	mov	w0, #0x0        ; =0
fffffff007704ce4: 52800001     	mov	w1, #0x0        ; =0
fffffff007704ce8: 97f3e9cf     	bl	0xfffffff0073ff424 <_vc_progress_set>
fffffff007704cec: 52800036     	mov	w22, #0x1       ; =1
fffffff007704cf0: d0ffce34     	adrp	x20, 0xfffffff0070ca000 <_ip6_sprintf.digits+0x68e6>
fffffff007704cf4: 9131aa94     	add	x20, x20, #0xc6a
fffffff007704cf8: 529d4c17     	mov	w23, #0xea60    ; =60000
fffffff007704cfc: d0ffce35     	adrp	x21, 0xfffffff0070ca000 <_ip6_sprintf.digits+0x68e6>
fffffff007704d00: 912f62b5     	add	x21, x21, #0xbd8
fffffff007704d04: 940af109     	bl	0xfffffff0079c1128 <_PE_boot_args>
fffffff007704d08: a90003f3     	stp	x19, x0, [sp]
fffffff007704d0c: aa1403e0     	mov	x0, x20
fffffff007704d10: 97eefec8     	bl	0xfffffff0072c4830 <_printf>
fffffff007704d14: aa1503e0     	mov	x0, x21
fffffff007704d18: 97eefec6     	bl	0xfffffff0072c4830 <_printf>
fffffff007704d1c: 1b177ec0     	mul	w0, w22, w23
fffffff007704d20: 9407f2f3     	bl	0xfffffff0079018ec <_IOSleep>
fffffff007704d24: 531f7ad6     	lsl	w22, w22, #1
fffffff007704d28: 17fffff7     	b	0xfffffff007704d04 <_bsd_init+0x92c>
fffffff007704d2c: 940371fb     	bl	0xfffffff0077e1518 <_imageboot_needed>
fffffff007704d30: f9465ec8     	ldr	x8, [x22, #0xcb8]
fffffff007704d34: f940bd09     	ldr	x9, [x8, #0x178]
fffffff007704d38: 911a4100     	add	x0, x8, #0x690
fffffff007704d3c: 91052121     	add	x1, x9, #0x148
fffffff007704d40: 9401bce1     	bl	0xfffffff0077740c4 <_microtime_with_abstime>
fffffff007704d44: 3900b3ff     	strb	wzr, [sp, #0x2c]
fffffff007704d48: 528c85e8     	mov	w8, #0x642f     ; =25647
fffffff007704d4c: 72aecca8     	movk	w8, #0x7665, lsl #16
fffffff007704d50: b9002be8     	str	w8, [sp, #0x28]
fffffff007704d54: 9100a3e0     	add	x0, sp, #0x28
fffffff007704d58: 97f7bc63     	bl	0xfffffff0074f3ee4 <_devfs_kernel_mount>
fffffff007704d5c: f9465ec0     	ldr	x0, [x22, #0xcb8]
fffffff007704d60: 94012831     	bl	0xfffffff00774ee24 <_siginit>
fffffff007704d64: 94000043     	bl	0xfffffff007704e70 <_bsd_utaskbootstrap>
fffffff007704d68: 97eee9cf     	bl	0xfffffff0072bf4a4 <_machine_timeout_bsd_init>
fffffff007704d6c: a9517bfd     	ldp	x29, x30, [sp, #0x110]
fffffff007704d70: a9504ff4     	ldp	x20, x19, [sp, #0x100]
fffffff007704d74: a94f57f6     	ldp	x22, x21, [sp, #0xf0]
fffffff007704d78: a94e5ff8     	ldp	x24, x23, [sp, #0xe0]
fffffff007704d7c: a94d67fa     	ldp	x26, x25, [sp, #0xd0]
fffffff007704d80: a94c6ffc     	ldp	x28, x27, [sp, #0xc0]
fffffff007704d84: 910483ff     	add	sp, sp, #0x120
fffffff007704d88: d65f03c0     	ret
fffffff007704d8c: d0ffce20     	adrp	x0, 0xfffffff0070ca000 <_ip6_sprintf.digits+0x68e6>
fffffff007704d90: 912bbc00     	add	x0, x0, #0xaef
fffffff007704d94: d0ffce22     	adrp	x2, 0xfffffff0070ca000 <_ip6_sprintf.digits+0x68e6>
fffffff007704d98: 912d3c42     	add	x2, x2, #0xb4f
fffffff007704d9c: 528050e1     	mov	w1, #0x287      ; =647
fffffff007704da0: 940c60fd     	bl	0xfffffff007a1d194 <_Assert>
fffffff007704da4: 528057e9     	mov	w9, #0x2bf      ; =703
fffffff007704da8: 14000005     	b	0xfffffff007704dbc <_bsd_init+0x9e4>
fffffff007704dac: 52805829     	mov	w9, #0x2c1      ; =705
fffffff007704db0: 14000003     	b	0xfffffff007704dbc <_bsd_init+0x9e4>
fffffff007704db4: f943c908     	ldr	x8, [x8, #0x790]
fffffff007704db8: 52805869     	mov	w9, #0x2c3      ; =707
fffffff007704dbc: d0ffce2a     	adrp	x10, 0xfffffff0070ca000 <_ip6_sprintf.digits+0x68e6>
fffffff007704dc0: 912bbd4a     	add	x10, x10, #0xaef
fffffff007704dc4: a90127ea     	stp	x10, x9, [sp, #0x10]
fffffff007704dc8: a90027e8     	stp	x8, x9, [sp]
fffffff007704dcc: d0ffca80     	adrp	x0, 0xfffffff007056000 <__ZN9ApplePMGR10gMetaClassE+0x576b70>
fffffff007704dd0: 91155000     	add	x0, x0, #0x554
fffffff007704dd4: 940c60e3     	bl	0xfffffff007a1d160 <_panic>
fffffff007704dd8: 940af0d4     	bl	0xfffffff0079c1128 <_PE_boot_args>
fffffff007704ddc: 52808308     	mov	w8, #0x418      ; =1048
fffffff007704de0: d0ffce29     	adrp	x9, 0xfffffff0070ca000 <_ip6_sprintf.digits+0x68e6>
fffffff007704de4: 912bbd29     	add	x9, x9, #0xaef
fffffff007704de8: a900a3e9     	stp	x9, x8, [sp, #0x8]
fffffff007704dec: f90003e0     	str	x0, [sp]
fffffff007704df0: d0ffce20     	adrp	x0, 0xfffffff0070ca000 <_ip6_sprintf.digits+0x68e6>
fffffff007704df4: 91303c00     	add	x0, x0, #0xc0f
fffffff007704df8: 940c60da     	bl	0xfffffff007a1d160 <_panic>
fffffff007704dfc: d0ffce28     	adrp	x8, 0xfffffff0070ca000 <_ip6_sprintf.digits+0x68e6>
fffffff007704e00: 912bbd08     	add	x8, x8, #0xaef
fffffff007704e04: 52808989     	mov	w9, #0x44c      ; =1100
fffffff007704e08: a90027e8     	stp	x8, x9, [sp]
fffffff007704e0c: d0ffce20     	adrp	x0, 0xfffffff0070ca000 <_ip6_sprintf.digits+0x68e6>
fffffff007704e10: 9130ec00     	add	x0, x0, #0xc3b
fffffff007704e14: 940c60d3     	bl	0xfffffff007a1d160 <_panic>

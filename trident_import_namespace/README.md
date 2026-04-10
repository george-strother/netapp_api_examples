# Create storage backend for NVMe/TCP protocol
```bash
$ kubectl apply -f trident-nvme-storage-backend.yaml
tridentbackendconfig.trident.netapp.io/backend-tbc-ontap-nvme configured
$ ./tridentctl get backend -n trident
+-----------------+----------------+--------------------------------------+--------+------------+---------+
|      NAME       | STORAGE DRIVER |                 UUID                 | STATE  | USER-STATE | VOLUMES |
+-----------------+----------------+--------------------------------------+--------+------------+---------+
| ontap-nvme-tcp  | ontap-san      | 12345678-abcd-1234-1234-abcd1234abcd | online | normal     |       0 |
+-----------------+----------------+--------------------------------------+--------+------------+---------+
```
# Create storage class for NVMe/TCP protocol
``` bash
$ kubectl apply -f storageclass-nvme.yaml
storageclass.storage.k8s.io/nvme-tcp created
$ kubectl get storageclass trident-nvme-block
NAME                 PROVISIONER             RECLAIMPOLICY   VOLUMEBINDINGMODE   ALLOWVOLUMEEXPANSION   AGE
trident-nvme-block   csi.trident.netapp.io   Delete          Immediate           false                  30m
```
# Check ONTAP output for vol/namespace before creating PVC
``` bash
cluster::> nvme namespace show -vserver nvmetcp -volume nvme_vol02                                
  (vserver nvme namespace show)
Vserver Path                             State      Size Subsystem       NSID
------- -------------------------------- ------- ------- ---------- ---------
nvmetcp
        /vol/nvme_vol02/noautoprovision  online     10GB -                  -
```

# Create pvc with imported namespace
``` bash
$ kubectl apply -f pvc-import-nvme-namespace.yaml
persistentvolumeclaim/nvme-vol02-noautoprovision created

$ kubectl get pvc -n namespace1
NAME                         STATUS   VOLUME                                     CAPACITY   ACCESS MODES   STORAGECLASS         VOLUMEATTRIBUTESCLASS   AGE
nvme-vol02-noautoprovision   Bound    pvc-68cf8535-b3b7-4d55-a41a-a219ff77dce9   10Gi       RWO            trident-nvme-block   <unset>                 17s

$ kubectl describe pvc nvme-vol02-noautoprovision -n namespace1 | tail -n 10

Events:
  Type    Reason                 Age                From     Message
  ----    ------                 ----               ----     -------
  Normal  ExternalProvisioning   28s (x2 over 28s)  persistentvolume-controller                                                                      Waiting for a volume to be created either by the external provisioner 'csi.trident.netapp.io' or manually by the system administrator. If volume creation is delayed, please verify that the provisioner is running and correctly registered.
  Normal  Provisioning           28s                csi.trident.netapp.io_trident-controller-6c9d99984d-wpxqg_bbcc3ac8-c4ad-4534-9ac2-855ea8ca380a  External provisioner is provisioning volume for claim "namespace1/nvme-vol02-noautoprovision"
  Normal  ProvisioningSuccess    27s                csi.trident.netapp.io                                                                           provisioned a volume
  Normal  ProvisioningSucceeded  27s                csi.trident.netapp.io_trident-controller-6c9d99984d-wpxqg_bbcc3ac8-c4ad-4534-9ac2-855ea8ca380a  Successfully provisioned volume pvc-68cf8535-b3b7-4d55-a41a-a219ff77dce9

$   kubectl get pv -n namespace1
NAME                                       CAPACITY   ACCESS MODES   RECLAIM POLICY   STATUS   CLAIM  STORAGECLASS         VOLUMEATTRIBUTESCLASS   REASON   AGE
pvc-68cf8535-b3b7-4d55-a41a-a219ff77dce9   10Gi       RWO            Delete           Bound    namespace1/nvme-vol02-noautoprovision   trident-nvme-block   <unset>                          51s
```
# create pod to test volume
``` bash
$ kubectl apply -f pod-test-using-imported-namespace.yaml -n namespace1
pod/test-pod-nvme created
$ kubectl describe pod test-pod-nvme -n namespace1 | tail -n 10

Events:
  Type    Reason                  Age   From                     Message
  ----    ------                  ----  ----                     -------
  Normal  Scheduled               9s    default-scheduler        Successfully assigned namespace1/test-pod-nvme to eagle-worker-30
  Normal  SuccessfulAttachVolume  9s    attachdetach-controller  AttachVolume.Attach succeeded for volume "pvc-68cf8535-b3b7-4d55-a41a-a219ff77dce9"
  Normal  SuccessfulMountVolume   2s    kubelet                  MapVolume.MapPodDevice succeeded for volume "pvc-68cf8535-b3b7-4d55-a41a-a219ff77dce9" globalMapPath "/var/lib/kubelet/plugins/kubernetes.io/csi/volumeDevices/pvc-68cf8535-b3b7-4d55-a41a-a219ff77dce9/dev"
  Normal  SuccessfulMountVolume   2s    kubelet                  MapVolume.MapPodDevice succeeded for volume "pvc-68cf8535-b3b7-4d55-a41a-a219ff77dce9" volumeMapPath "/var/lib/kubelet/pods/9c1f4900-3790-40d4-b68c-e7d9aca4337b/volumeDevices/kubernetes.io~csi"
  Normal  Pulling                 2s    kubelet                  Pulling image "busybox:latest"
  Normal  Pulled                  1s    kubelet                  Successfully pulled image "busybox:latest" in 175ms (175ms including waiting). Image size: 2222002 bytes.
  Normal  Created                 1s    kubelet                  Created container: test-container
  Normal  Started                 1s    kubelet                  Started container test-container

$ kubectl exec -n namespace1 test-pod-nvme -- sh -c "ls -la /dev/nvme* && echo '---' && fdisk -l /dev/nvme-data 2>&1 | head -10"
brw-rw----    1 root     disk      259,  55 Apr 10 21:46 /dev/nvme-data
---
Note: sector size is 4096 (not 512)
Disk /dev/nvme-data: 10 GB, 10737418240 bytes, 20971520 sectors
1280 cylinders, 64 heads, 32 sectors/track
Units: sectors of 1 * 4096 = 4096 bytes

Disk /dev/nvme-data doesn't contain a valid partition table
```

# Check ONTAP output for vol/namespace after creating PVC
``` bash
cluster::> nvme namespace show -vserver nvmetcp -volume nvme_vol02                   
  (vserver nvme namespace show)
Vserver Path                             State      Size Subsystem       NSID
------- -------------------------------- ------- ------- ---------- ---------
nvmetcp
        /vol/nvme_vol02/noautoprovision  online     10GB trident_subsystem_e83fad55-5f8a-4b08-b985-cc466497f06f_1 
                                                                    00000001h

cluster::> nvme subsystem show -subsystem trident_subsystem_e83fad55-5f8a-4b08-b985-cc466497f06f_1
  (vserver nvme subsystem show)
Vserver Subsystem    Target NQN
------- ------------ --------------------------------------------------------
nvmetcp
        trident_subsystem_e83fad55-5f8a-4b08-b985-cc466497f06f_1 
                     nqn.1992-08.com.netapp:sn.c108023411b011f19cb7d039ead13069:subsystem.trident_subsystem_e83fad55-5f8a-4b08-b985-cc466497f06f_1
```

# Delete pod and pvc
``` bash
$ kubectl delete pod test-pod-nvme -n namespace1 
pod "test-pod-nvme" deleted from namespace1 namespace

$ kubectl delete pvc -n namespace1 nvme-vol02-noautoprovision
persistentvolumeclaim "nvme-vol02-noautoprovision" deleted from namespace1 namespace

$ kubectl get pv -n namespace1
No resources found

```

# check ONTAP output for vol/namespace after deleting PVC
``` bash
cluster::> nvme namespace show -vserver nvmetcp -volume nvme_vol02           
  (vserver nvme namespace show)
Vserver Path                             State      Size Subsystem       NSID
------- -------------------------------- ------- ------- ---------- ---------
nvmetcp
        /vol/nvme_vol02/noautoprovision  online     10GB -                  -
```
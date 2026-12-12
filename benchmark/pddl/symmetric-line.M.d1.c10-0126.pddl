(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 - aircraft
            person1 person2 person3 person4 person5 person6 person7 person8 person9 person10 person11 person12 person13 person14 person15 person16 person17 - person
            city0 city1 city2 city3 city4 city5 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 10)
         (= (citythreat city2) 10)
         (= (citythreat city3) 7)
         (= (citythreat city4) 6)
         (= (citythreat city5) 0)
         
; city1
         (= (timeTerre city0 city1) 12)
         (route city0 city1)
         (= (timeTerre city1 city0) 12)
         (route city1 city0)
         (= (timeTerre city5 city1) 12)
         (route city5 city1)
         (= (timeTerre city1 city5) 12)
         (route city1 city5)
         (= (timeTerre city1 city2) 9)
         (route city1 city2)
         (= (timeTerre city1 city3) 30)
         (route city1 city3)
         (= (timeTerre city1 city4) 45)
         (route city1 city4)
         
; city2
         (= (timeTerre city0 city2) 10)
         (route city0 city2)
         (= (timeTerre city2 city0) 10)
         (route city2 city0)
         (= (timeTerre city5 city2) 10)
         (route city5 city2)
         (= (timeTerre city2 city5) 10)
         (route city2 city5)
         (= (timeTerre city2 city1) 9)
         (route city2 city1)
         (= (timeTerre city2 city3) 39)
         (route city2 city3)
         (= (timeTerre city2 city4) 36)
         (route city2 city4)
         
; city3
         (= (timeTerre city0 city3) 38)
         (route city0 city3)
         (= (timeTerre city3 city0) 38)
         (route city3 city0)
         (= (timeTerre city5 city3) 38)
         (route city5 city3)
         (= (timeTerre city3 city5) 38)
         (route city3 city5)
         (= (timeTerre city3 city1) 30)
         (route city3 city1)
         (= (timeTerre city3 city2) 39)
         (route city3 city2)
         (= (timeTerre city3 city4) 75)
         (route city3 city4)
         
; city4
         (= (timeTerre city0 city4) 39)
         (route city0 city4)
         (= (timeTerre city4 city0) 39)
         (route city4 city0)
         (= (timeTerre city5 city4) 39)
         (route city5 city4)
         (= (timeTerre city4 city5) 39)
         (route city4 city5)
         (= (timeTerre city4 city1) 45)
         (route city4 city1)
         (= (timeTerre city4 city2) 36)
         (route city4 city2)
         (= (timeTerre city4 city3) 75)
         (route city4 city3)
         
; plane init
         (at plane1 city0)
         (libre plane1)
         
; person init
         (at person1 city0)
         (at person2 city0)
         (at person3 city0)
         (at person4 city0)
         (at person5 city0)
         (at person6 city0)
         (at person7 city0)
         (at person8 city0)
         (at person9 city0)
         (at person10 city0)
         (at person11 city0)
         (at person12 city0)
         (at person13 city0)
         (at person14 city0)
         (at person15 city0)
         (at person16 city0)
         (at person17 city0)
         
)
(:goal (and 
         (at person1 city5)
         (at person2 city5)
         (at person3 city5)
         (at person4 city5)
         (at person5 city5)
         (at person6 city5)
         (at person7 city5)
         (at person8 city5)
         (at person9 city5)
         (at person10 city5)
         (at person11 city5)
         (at person12 city5)
         (at person13 city5)
         (at person14 city5)
         (at person15 city5)
         (at person16 city5)
         (at person17 city5)
         (at plane1 city5)
         ))
  (:metric (and (minimize (total-time)) (minimize (total-cost)))))

; Durations : 
; 12 10 38 39 
; Costs : 
; 10 10 7 6 
; Central flights : 
; 0 9 30 45 
; 9 0 39 36 
; 30 39 0 75 
; 45 36 75 0 